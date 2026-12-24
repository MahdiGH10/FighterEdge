import 'package:fighter_edge/theme/app_colors.dart';
import 'package:fighter_edge/theme/glass_policy.dart';
import 'package:fighter_edge/theme/poster.dart';
import 'package:fighter_edge/widgets/glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(
  Widget child, {
  GlassPolicy policy = const GlassPolicy(),
  bool highContrast = false,
  double width = 390,
}) =>
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(highContrast: highContrast),
        child: GlassPolicyScope(
          policy: policy,
          child: BackdropGroup(
            child: Scaffold(
              body: SizedBox(
                width: width,
                child: Align(alignment: Alignment.topLeft, child: child),
              ),
            ),
          ),
        ),
      ),
    );

const _navLabel = SizedBox(height: 56, width: 390, child: Text('Home'));

/// Every setting the old glass had. The surface must look the same in all of
/// them, because it is opaque now.
const _policies = {
  'default': GlassPolicy(),
  'slow frames': GlassPolicy(slowFrames: true),
  'Reduce transparency': GlassPolicy(reduceTransparency: true),
};

void main() {
  Color fillOf(WidgetTester tester) => tester
      .widget<ColoredBox>(find.descendant(
          of: find.byType(GlassSurface), matching: find.byType(ColoredBox)))
      .color;

  group('GlassSurface', () {
    for (final MapEntry(key: name, value: policy) in _policies.entries) {
      testWidgets('a bar is solid and never blurs: $name', (tester) async {
        await tester.pumpWidget(_host(
          const GlassSurface(kind: GlassKind.nav, child: _navLabel),
          policy: policy,
        ));
        expect(find.byType(BackdropFilter), findsNothing);
        expect(fillOf(tester), AppColors.backgroundRaised);
        expect(fillOf(tester).a, 1);
      });

      testWidgets('a sheet is solid and never blurs: $name', (tester) async {
        await tester.pumpWidget(_host(
          const GlassSurface(kind: GlassKind.sheet, child: _navLabel),
          policy: policy,
        ));
        expect(find.byType(BackdropFilter), findsNothing);
        expect(fillOf(tester), AppColors.surface);
        expect(fillOf(tester).a, 1);
      });
    }

    testWidgets('solid in high contrast, without any policy scope',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(highContrast: true),
          child: const Scaffold(
            body: GlassSurface(kind: GlassKind.nav, child: _navLabel),
          ),
        ),
      ));
      expect(find.byType(BackdropFilter), findsNothing);
      expect(fillOf(tester), AppColors.backgroundRaised);
    });

    testWidgets('a hidden tab (tickers off) draws no blur', (tester) async {
      await tester.pumpWidget(_host(
        const TickerMode(
          enabled: false,
          child: GlassSurface(kind: GlassKind.nav, child: _navLabel),
        ),
      ));
      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('any number of surfaces costs no blur', (tester) async {
      await tester.pumpWidget(_host(Column(children: [
        for (var i = 0; i < 4; i++)
          const GlassSurface(kind: GlassKind.nav, child: SizedBox(height: 8)),
      ])));
      expect(find.byType(GlassSurface), findsNWidgets(4));
      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the rule runs along the edge that faces the content',
        (tester) async {
      Future<Border> ruleOf(GlassKind kind, GlassEdge? edge) async {
        await tester.pumpWidget(
            _host(GlassSurface(kind: kind, edge: edge, child: _navLabel)));
        final box = tester.widget<DecoratedBox>(find.descendant(
            of: find.byType(GlassSurface),
            matching: find.byType(DecoratedBox)));
        return (box.decoration as BoxDecoration).border! as Border;
      }

      final header = await ruleOf(GlassKind.nav, GlassEdge.bottom);
      expect(header.top, BorderSide.none);
      expect(header.bottom.width, PosterTokens.rule);
      final sheet = await ruleOf(GlassKind.sheet, null);
      expect(sheet.bottom, BorderSide.none);
      expect(sheet.top.width, PosterTokens.ruleHeavy);
      expect(sheet.top.color, AppColors.textPrimary);
    });

    testWidgets('rounded sheet corners clip the surface', (tester) async {
      await tester.pumpWidget(_host(
        const GlassSurface(
          kind: GlassKind.sheet,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          child: SizedBox(height: 100, width: 390),
        ),
      ));
      final clip = tester.widget<ClipRRect>(find.descendant(
          of: find.byType(GlassSurface), matching: find.byType(ClipRRect)));
      expect(clip.borderRadius,
          const BorderRadius.vertical(top: Radius.circular(24)));
    });

    testWidgets('a hero kind is refused', (tester) async {
      expect(
        () => GlassSurface(kind: GlassKind.hero, child: const SizedBox()),
        throwsAssertionError,
      );
    });
  });

  group('GlassCard', () {
    testWidgets('never blurs, at any level', (tester) async {
      for (final policy in const [
        GlassPolicy(),
        GlassPolicy(slowFrames: true),
        GlassPolicy(reduceTransparency: true),
      ]) {
        await tester.pumpWidget(_host(
          const GlassCard(child: Text('Today')),
          policy: policy,
        ));
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('Today'), findsOneWidget);
      }
    });

    testWidgets('is the same opaque block at every setting and tone',
        (tester) async {
      for (final policy in _policies.values) {
        for (final tone in GlassTone.values) {
          await tester.pumpWidget(_host(
            GlassCard(tone: tone, child: const Text('Today')),
            policy: policy,
          ));
          final box = tester.widget<DecoratedBox>(find.descendant(
              of: find.byType(GlassCard), matching: find.byType(DecoratedBox)));
          final decoration = box.decoration as BoxDecoration;
          expect(decoration.color, AppColors.surface);
          expect(decoration.gradient, isNull);
          expect(decoration.boxShadow, isNull);
          expect(decoration.borderRadius, isNull);
        }
      }
    });

    testWidgets('lays out inside 320px at 200% text without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
              size: Size(320, 640), textScaler: TextScaler.linear(2)),
          child: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: GlassCard(
                  child: Text('Wrestling, 6 rounds, about 50 minutes')),
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
    });
  });
}
