import 'dart:io';

import 'package:fighter_edge/debug/component_gallery_screen.dart';
import 'package:fighter_edge/theme/app_theme.dart';
import 'package:fighter_edge/theme/glass_policy.dart';
import 'package:fighter_edge/widgets/press_scale.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final oswald = FontLoader('Oswald')
      ..addFont(rootBundle.load('assets/fonts/Oswald-Variable.ttf'));
    final barlow = FontLoader('Barlow')
      ..addFont(rootBundle.load('assets/fonts/barlow/Barlow-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/barlow/Barlow-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/barlow/Barlow-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/barlow/Barlow-Bold.ttf'));
    final archivo = FontLoader('Archivo')
      ..addFont(rootBundle.load('assets/fonts/archivo/Archivo-Variable.ttf'));
    final materialIcons = FontLoader('MaterialIcons')
      ..addFont(_loadMaterialIconsFont());
    final phosphorRegular = FontLoader('PhosphorRegular')
      ..addFont(rootBundle.load('assets/fonts/phosphor/Phosphor-Regular.ttf'));
    final phosphorFill = FontLoader('PhosphorFill')
      ..addFont(rootBundle.load('assets/fonts/phosphor/Phosphor-Fill.ttf'));
    await Future.wait([
      oswald.load(),
      archivo.load(),
      barlow.load(),
      materialIcons.load(),
      phosphorRegular.load(),
      phosphorFill.load(),
    ]);
  });

  setUp(() {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.platformDispatcher.views.first.devicePixelRatio = 1;
  });

  tearDown(() {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.platformDispatcher.views.first.resetPhysicalSize();
    binding.platformDispatcher.views.first.resetDevicePixelRatio();
  });

  Future<void> pumpGallery(
    WidgetTester tester, {
    required double textScale,
    GlassPolicy glass = const GlassPolicy(),
  }) async {
    final binding = TestWidgetsFlutterBinding.instance;
    final size = Size(390, textScale > 1 ? 9000 : 6400);
    binding.platformDispatcher.views.first.physicalSize = size;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: GlassPolicyScope(
            policy: glass,
            child: BackdropGroup(child: const ComponentGalleryScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'component gallery matches baseline at default text scale',
    (tester) async {
      await pumpGallery(tester, textScale: 1);

      await expectLater(
        find.byType(ComponentGalleryScreen),
        matchesGoldenFile('goldens/component_gallery_default.png'),
      );
    },
    tags: 'golden',
  );

  // The solid level is what Reduce transparency, high contrast and the slow
  // device fallback look like: same layout, no glow, opaque surfaces.
  testWidgets(
    'component gallery matches baseline at the solid glass level',
    (tester) async {
      await pumpGallery(
        tester,
        textScale: 1,
        glass: const GlassPolicy(reduceTransparency: true),
      );

      await expectLater(
        find.byType(ComponentGalleryScreen),
        matchesGoldenFile('goldens/component_gallery_solid.png'),
      );
    },
    tags: 'golden',
  );

  testWidgets(
    'component gallery matches baseline at the tinted glass level',
    (tester) async {
      await pumpGallery(
        tester,
        textScale: 1,
        glass: const GlassPolicy(slowFrames: true),
      );

      await expectLater(
        find.byType(ComponentGalleryScreen),
        matchesGoldenFile('goldens/component_gallery_tinted.png'),
      );
    },
    tags: 'golden',
  );

  testWidgets(
    'component gallery survives large text scale',
    (tester) async {
      await pumpGallery(tester, textScale: 1.6);

      await expectLater(
        find.byType(ComponentGalleryScreen),
        matchesGoldenFile('goldens/component_gallery_large_text.png'),
      );
    },
    tags: 'golden',
  );

  testWidgets(
    'PressScale pressed state matches baseline',
    (tester) async {
      await pumpGallery(tester, textScale: 1);

      final gesture = await tester
          .startGesture(tester.getCenter(find.byType(PressScale).last));
      await tester.pump(MotionTokens.press);

      await expectLater(
        find.byType(ComponentGalleryScreen),
        matchesGoldenFile('goldens/component_gallery_pressed.png'),
      );

      await gesture.up();
    },
    tags: 'golden',
  );
}

Future<ByteData> _loadMaterialIconsFont() async {
  const relativeFontPaths = [
    // Flutter's artifact name is case-sensitive on Linux runners. Windows
    // accepts both spellings, which previously masked this CI-only failure.
    'bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    'bin/cache/artifacts/material_fonts/materialicons-regular.otf',
  ];

  final candidates = [
    if (Platform.environment['FLUTTER_ROOT'] case final root?)
      ...relativeFontPaths.map(
        (relativePath) => _joinPath([
          root,
          ...relativePath.split('/'),
        ]),
      ),
    ...relativeFontPaths.map(
      (relativePath) => _joinPath([
        'C:',
        'src',
        'flutter',
        ...relativePath.split('/'),
      ]),
    ),
  ];

  for (final candidate in candidates) {
    final file = File(candidate);
    if (file.existsSync()) {
      return ByteData.sublistView(await file.readAsBytes());
    }
  }

  throw StateError('Material Icons font not found for golden tests.');
}

String _joinPath(List<String> parts) => parts.join(Platform.pathSeparator);
