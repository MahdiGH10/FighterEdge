import 'dart:io';
import 'dart:ui' as ui;

import 'package:fighter_edge/auth/local_auth_repository.dart';
import 'package:fighter_edge/billing/billing_gateway.dart';
import 'package:fighter_edge/features/edge_fuel/data/edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/recipe_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/barcode_scanner.dart';
import 'package:fighter_edge/features/training_plan/presentation/plan_controller.dart';
import 'package:fighter_edge/l10n/gen/app_localizations.dart';
import 'package:fighter_edge/notifications/reminder_gateway.dart';
import 'package:fighter_edge/privacy/consent.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'assets.dart';
import 'config.dart';
import 'fakes.dart';
import 'screens.dart';
import 'world.dart';

/// Something that went wrong while a screen was built, walked or drawn.
class Problem {
  Problem(this.entry, this.config, this.message, {this.where});

  final String entry;
  final ShotConfig config;
  final String message;

  /// `lib/...dart:line` of the widget at fault, when Flutter knows it.
  final String? where;

  @override
  String toString() =>
      '$entry [$config] $message${where == null ? '' : ' ($where)'}';
}

/// Drives one screen of the catalogue: mounts the app, walks to the state and
/// takes the picture.
///
/// Walks find things by key, by the app's own l10n strings ([label]) or by
/// type, never by hardcoded English, so they work in every language and
/// survive a restyle.
class Driver {
  Driver(this.tester, this.config, this.id);

  final WidgetTester tester;
  final ShotConfig config;
  final String id;
  final problems = <Problem>[];
  final _root = GlobalKey(debugLabel: 'design-shot');

  /// The app's words in the language of this run.
  L get l => lookupL(config.locale);

  // --- Running an entry ----------------------------------------------------

  /// Opens [entry] at [config], runs [then] on it, and takes everything down
  /// again. Every exception and overflow on the way lands in the returned
  /// list; nothing is thrown, so one bad screen never hides the next.
  static Future<List<Problem>> run(
    WidgetTester tester,
    ScreenEntry entry,
    ShotConfig config, {
    Future<void> Function(Driver driver)? then,
  }) async {
    final driver = Driver(tester, config, entry.id);
    final view = tester.view;
    final size = config.size;
    view
      ..devicePixelRatio = 2
      ..physicalSize = Size(size.width * 2, size.height * 2)
      ..padding = FakeViewPadding(top: size.top * 2, bottom: size.bottom * 2)
      ..viewPadding =
          FakeViewPadding(top: size.top * 2, bottom: size.bottom * 2);
    tester.platformDispatcher.textScaleFactorTestValue = config.scale;

    final oldOnError = FlutterError.onError;
    FlutterError.onError = driver._record;
    // Tests replace shadows with solid blocks unless told not to.
    debugDisableShadows = false;
    try {
      await entry.open(driver);
      await then?.call(driver);
    } catch (error, stack) {
      driver.problems.add(Problem(
        entry.id,
        config,
        'walk failed: ${_firstLine(error)}',
        where: _appFrame('$stack'),
      ));
    } finally {
      try {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 6));
      } finally {
        debugDisableShadows = true;
        FlutterError.onError = oldOnError;
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        view.reset();
      }
    }
    return driver.problems;
  }

  void _record(FlutterErrorDetails details) {
    final problem = Problem(
      id,
      config,
      _firstLine(details.exception),
      where: _appFrame(details.toString()),
    );
    // The same overflow on the same line is one problem, not one per frame.
    final same = problems
        .any((p) => p.where == problem.where && p.message == problem.message);
    if (!same) problems.add(problem);
  }

  static String _firstLine(Object error) =>
      '$error'.trim().split('\n').first.trim();

  static String? _appFrame(String text) {
    final normal = text.replaceAll('%5C', '/').replaceAll(r'\', '/');
    final inLib = RegExp(r'(?:fighter_edge/)(lib/)?([\w/]+\.dart):(\d+)');
    for (final m in inLib.allMatches(normal)) {
      final path = m.group(2)!;
      if (path.startsWith('test/')) continue;
      return 'lib/$path:${m.group(3)}';
    }
    return null;
  }

  // --- Mounting ------------------------------------------------------------

  /// Mounts [home] for a signed-in [world].
  Future<void> openWorld(
    World world,
    Widget home, {
    bool settle = true,
    FoodCatalogRepository? foods,
    RecipeCatalogRepository? recipes,
    BarcodeScanner scanner = const FakeScanner(ScanCancelled()),
    ReminderGateway? reminders,
    ConsentController? consent,
  }) =>
      open(
        home,
        repo: world.repo,
        state: world.state,
        plan: world.plan,
        fuel: world.fuel,
        world: world,
        store: world.store,
        foods: foods,
        recipes: recipes,
        scanner: scanner,
        reminders: reminders,
        consent: consent,
        settle: settle,
      );

  /// Mounts [home]. With [settle] false only the first frame is drawn, for
  /// loading states and screens that run on a timer.
  Future<void> open(
    Widget home, {
    required LocalAuthRepository repo,
    AppState? state,
    PlanController? plan,
    EdgeFuelRepository? fuel,
    World? world,
    BillingGateway? store,
    FoodCatalogRepository? foods,
    RecipeCatalogRepository? recipes,
    BarcodeScanner scanner = const FakeScanner(ScanCancelled()),
    ReminderGateway? reminders,
    ConsentController? consent,
    bool settle = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fe_locale', config.lang);
    for (final MapEntry(:key, :value) in config.theme.prefs.entries) {
      switch (value) {
        case final bool v:
          await prefs.setBool(key, v);
        case final String v:
          await prefs.setString(key, v);
      }
    }
    await tester.pumpWidget(RepaintBoundary(
      key: _root,
      child: designApp(
        home,
        locale: config.locale,
        repo: repo,
        state: state,
        plan: plan,
        fuel: fuel,
        fights: world?.fights,
        store: store,
        foods: foods,
        recipes: recipes,
        scanner: scanner,
        reminders: reminders,
        consent: consent,
      ),
    ));
    if (settle) await this.settle();
  }

  /// Mounts [app] as it is, for what is drawn before the app has providers.
  Future<void> openRaw(Widget app) async {
    await tester.pumpWidget(RepaintBoundary(key: _root, child: app));
    await settle();
  }

  // --- Reading the app -----------------------------------------------------

  /// A context below the app's providers, navigator and theme.
  BuildContext get context => tester.element(find
      .descendant(of: find.byType(Navigator), matching: find.byType(Overlay))
      .first);

  T read<T>() => context.read<T>();

  // --- Time ----------------------------------------------------------------

  /// Like pumpAndSettle, but an endless animation (a pulse, a shimmer) is
  /// taken as it is after a few seconds instead of failing.
  Future<void> settle() async {
    const step = Duration(milliseconds: 100);
    for (var i = 0; i < 40; i++) {
      await tester.pump(step);
      if (!tester.binding.hasScheduledFrame) return;
    }
  }

  Future<void> wait(Duration duration) async {
    await tester.pump(duration);
    await tester.pump(const Duration(milliseconds: 400));
  }

  // --- Finding -------------------------------------------------------------

  /// Finds [text] as the athlete reads or hears it: on a Text, a semantics
  /// label or a tooltip, ignoring case (a restyle may set it in capitals).
  Finder label(String text) {
    final wanted = _plain(text);
    return find.byWidgetPredicate(
      (w) => switch (w) {
        Text() => _plain(w.data ?? w.textSpan?.toPlainText() ?? '') == wanted,
        Semantics() => _plain(w.properties.label ?? '') == wanted,
        Tooltip() => _plain(w.message ?? '') == wanted,
        _ => false,
      },
      description: 'label "$text"',
    );
  }

  static String _plain(String s) => s.trim().toLowerCase();

  Finder key(String value) => find.byKey(ValueKey(value));

  /// The first of [finders] that is on screen (or can be scrolled to).
  Future<Finder> firstOf(List<Finder> finders) async {
    for (final f in finders) {
      if (f.evaluate().isNotEmpty) return f;
    }
    for (final f in finders) {
      if (await _scrollTo(f)) return f;
    }
    throw StateError('None of: ${finders.join(' | ')}');
  }

  List<ScrollableState> get _verticalScrollables => [
        for (final e in find.byType(Scrollable).evaluate())
          if ((e as StatefulElement).state case final ScrollableState s
              when s.position.hasContentDimensions &&
                  s.position.axis == Axis.vertical &&
                  s.position.maxScrollExtent > 0)
            s,
      ];

  /// Lists only build what is near the viewport, so look further down.
  Future<bool> _scrollTo(Finder finder) async {
    for (final scrollable in _verticalScrollables.reversed) {
      final position = scrollable.position;
      final start = position.pixels;
      var offset = 0.0;
      while (true) {
        position.jumpTo(offset);
        await tester.pump();
        if (finder.evaluate().isNotEmpty) return true;
        if (offset >= position.maxScrollExtent) break;
        offset = (offset + position.viewportDimension * .6)
            .clamp(0, position.maxScrollExtent)
            .toDouble();
      }
      position.jumpTo(start);
      await tester.pump();
    }
    return false;
  }

  /// Brings [finder] into the middle of its list and returns what to tap.
  Future<Finder> show(Finder finder) async {
    if (finder.evaluate().isEmpty && !await _scrollTo(finder)) {
      throw StateError('Not on screen: $finder');
    }
    var target = finder.hitTestable();
    if (target.evaluate().isEmpty) target = finder;
    await Scrollable.ensureVisible(target.evaluate().last, alignment: .5);
    await tester.pump();
    final hit = finder.hitTestable();
    return hit.evaluate().isEmpty ? finder.last : hit.first;
  }

  Future<void> tap(Finder finder, {bool settle = true}) async {
    await tester.tap(await show(finder));
    await (settle ? this.settle() : tester.pump());
  }

  Future<void> type(Finder field, String text) async {
    await tester.enterText(await show(field), text);
    await tester.pump();
  }

  /// Room taken by the on-screen keyboard. It is not drawn: the PNG shows the
  /// app's background where the keyboard would be.
  Future<void> showKeyboard() async {
    final height = config.size.height < 700 ? 250.0 : 336.0;
    tester.view.viewInsets = FakeViewPadding(bottom: height * 2);
    tester.view.padding = FakeViewPadding(top: config.size.top * 2);
    await settle();
  }

  // --- Looking -------------------------------------------------------------

  /// Runs [visit] on the screen as it opened and then on every further
  /// screenful of its main list, at most [max] in all.
  Future<void> eachPage(
    Future<void> Function(int page) visit, {
    int max = 12,
  }) async {
    await visit(1);
    // The list the athlete would scroll: the tallest one of the top route.
    final lists = _verticalScrollables
        .where((s) =>
            s.context.mounted &&
            find
                .byElementPredicate((e) => e == s.context)
                .hitTestable()
                .evaluate()
                .isNotEmpty)
        .toList()
      ..sort((a, b) =>
          b.position.viewportDimension.compareTo(a.position.viewportDimension));
    if (lists.isEmpty) return;
    final position = lists.first.position;
    for (var page = 2; page <= max; page++) {
      if (position.pixels >= position.maxScrollExtent - 1) return;
      position.jumpTo((position.pixels + position.viewportDimension * .8)
          .clamp(0, position.maxScrollExtent)
          .toDouble());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await visit(page);
    }
  }

  /// Everything on screen, for tests that read pixels.
  RenderRepaintBoundary get canvas =>
      _root.currentContext!.findRenderObject()! as RenderRepaintBoundary;

  /// Writes the screen to [path] at 2x.
  Future<void> snap(String path) async {
    await loadImagesOnScreen(tester);
    final boundary = canvas;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      File(path)
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });
  }
}
