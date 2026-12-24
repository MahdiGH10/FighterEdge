import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

bool _fontsLoaded = false;

/// Loads every font family the app declares (from FontManifest.json, so a font
/// added to pubspec.yaml is picked up with no change here), plus the two faces
/// Material itself uses on a phone: MaterialIcons and Roboto.
///
/// Without this a widget test draws every letter as a box.
Future<void> loadAppFonts() async {
  if (_fontsLoaded) return;
  TestWidgetsFlutterBinding.ensureInitialized();
  final manifest = jsonDecode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<dynamic>;
  final families = <String>{};
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final family = entry['family'] as String;
    final loader = FontLoader(family);
    for (final font
        in (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
    families.add(family);
  }
  if (!families.contains('MaterialIcons')) {
    await _loadFromSdk('MaterialIcons', ['MaterialIcons-Regular.otf']);
  }
  if (!families.contains('Roboto')) {
    await _loadFromSdk('Roboto', [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ]);
  }
  _fontsLoaded = true;
}

Future<void> _loadFromSdk(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(_sdkFont(file));
  }
  await loader.load();
}

Future<ByteData> _sdkFont(String name) async {
  final roots = [
    if (Platform.environment['FLUTTER_ROOT'] case final root?) root,
    'C:/src/flutter',
  ];
  for (final root in roots) {
    final dir = Directory('$root/bin/cache/artifacts/material_fonts');
    if (!dir.existsSync()) continue;
    for (final file in dir.listSync().whereType<File>()) {
      if (file.uri.pathSegments.last.toLowerCase() == name.toLowerCase()) {
        return ByteData.sublistView(file.readAsBytesSync());
      }
    }
  }
  throw StateError('$name not found in the Flutter SDK (set FLUTTER_ROOT).');
}

/// Decodes every image on screen. Images decode outside the fake test clock,
/// so without this they are simply missing from the picture.
Future<void> loadImagesOnScreen(WidgetTester tester) async {
  final wanted = <(ImageProvider, Element)>[];
  void visit(Element element) {
    switch (element.widget) {
      case Image(:final image):
        wanted.add((image, element));
      case DecoratedBox(decoration: BoxDecoration(image: final image?)):
        wanted.add((image.image, element));
      case Ink(decoration: BoxDecoration(image: final image?)):
        wanted.add((image.image, element));
    }
    element.visitChildren(visit);
  }

  for (final root in find.byType(MaterialApp).evaluate()) {
    visit(root);
  }
  if (wanted.isEmpty) return;
  await tester.runAsync(() async {
    for (final (image, element) in wanted) {
      await precacheImage(image, element, onError: (_, __) {})
          .timeout(const Duration(seconds: 10), onTimeout: () {});
    }
  });
  await tester.pump();
}
