import 'package:cutout_studio/main.dart';
import 'package:cutout_studio/studio_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('system palette is distinct in both modes, while fallback is stable', () {
    final fallback = studioColorScheme(Brightness.dark);
    expect(fallback.primary, studioColorScheme(Brightness.dark).primary);
    const wallpaper = Color(0xffb357d5);
    for (final brightness in Brightness.values) {
      final theme = studioTheme(brightness: brightness, dynamicSeed: wallpaper);
      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.brightness, brightness);
      expect(theme.colorScheme.primary,
        isNot(studioColorScheme(brightness).primary));
      expect(theme.scaffoldBackgroundColor, theme.colorScheme.surface);
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets('expressive import tile and brand stay usable in $brightness',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var imports = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: studioTheme(brightness: brightness),
            home: Scaffold(
              appBar: AppBar(
                title: const StudioBrand(),
                actions: const [LocalBadge(), SizedBox(width: 16)],
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ImportCard(home: true, onImport: () => imports++),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Cutout Studio'), findsOneWidget);
        expect(find.text('Local editing'), findsOneWidget);
        await tester.tap(find.text('Create New Poster'));
        expect(imports, 1);
        expect(tester.takeException(), isNull);
      });
  }
}
