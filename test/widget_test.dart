import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:cutout_studio/main.dart';
import 'package:cutout_studio/models/project.dart';
import 'package:cutout_studio/models/product_cutout.dart';

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:cutout_studio/services/project_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('local poster storage survives reopening, edits and deletion', () async {
    final dir = Directory.systemTemp.createTempSync('studio-');
    addTearDown(() => dir.deleteSync(recursive: true));
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => dir.path);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final p = newProject()
      ..texture = 3
      ..style = 1
      ..margin = .1;
    final storage = ProjectStorage();
    await storage.saveProject(p);
    expect((await ProjectStorage().listProjects()).single.texture, 3);
    p.name = 'Shoes';
    await storage.saveProject(p);
    expect((await storage.loadProject(p.id))!.name, 'Shoes');
    expect(await storage.projectCount(), 1);
    await storage.deleteProject(p.id);
    expect(await storage.loadProject(p.id), isNull);
  });
  testWidgets(
    'phone canvas: text, duplicate, delete, style, layout and preview',
    (t) async {
      t.view.physicalSize = const Size(360, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(home: Editor(newProject())));
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f.first);
        await t.pumpAndSettle();
        await t.tap(f.first);
        await t.pumpAndSettle();
      }

      await tap(find.text('Text'));
      await tap(find.text('Add text'));
      await t.enterText(find.byType(TextFormField), 'Gold');
      await tap(find.text('Apply'));
      expect(find.text('Gold'), findsOneWidget);
      await tap(find.byTooltip('Duplicate'));
      expect(find.text('Gold'), findsNWidgets(2));
      await tap(find.byTooltip('Delete'));
      await tap(find.text('Gold'));
      await tap(find.text('Text'));
      await tap(find.text('Playfair'));
      await tap(find.byTooltip('Bold'));
      await tap(find.text('Done'));
      expect(t.widget<Text>(find.text('Gold')).style!.fontFamily, 'Playfair');
      await tap(find.text('Layout'));
      await tap(find.text('Tall'));
      await tap(find.text('Done'));
      await tap(find.text('Background'));
      await tap(find.text('Paper'));
      await tap(find.text('Done'));
      await tap(find.text('Canvas'));
      await tap(find.text('Instagram Story'));
      expect(find.text('1080 × 1920'), findsOneWidget);
      await tap(find.byTooltip('Preview'));
      await tap(find.byTooltip('Edit'));
      expect(find.text('Gold'), findsOneWidget);
    },
  );
  test('mixed product bounds fit the canvas without overlap after reload', () {
    for (final mode in [0, 1, 2]) {
      final p = newProject();
      for (int i = 1; i < 9; i++) {
        final size = Size(120 * i.toDouble(), 600);
        p.layers.add(
          PosterLayer(
            id: '$i',
            type: LayerType.product,
            position: Offset.zero,
            cutout: ProductCutout(
              id: '$i',
              originalImage: File('src'),
              cutoutImage: File('png'),
              originalSize: size,
              cutoutSize: size,
              productBounds: Offset.zero & size,
            ),
          ),
        );
      }
      arrange(p, mode);
      final boxes = <Rect>[];
      for (final l in Project.fromJsonString(p.toJsonString()).layers) {
        final s = l.cutout!.cutoutSize * l.scale;
        final box = Rect.fromCenter(
          center: l.position,
          width: s.width,
          height: s.height,
        );
        expect(boxes.any(box.overlaps), false);
        expect(box.left, greaterThan(0));
        expect(box.right, lessThan(1080));
        expect(box.top, greaterThan(0));
        expect(box.bottom, lessThan(1080));
        boxes.add(box);
      }
    }
  });
  testWidgets('apply a template, undo and redo', (t) async {
    await t.pumpWidget(MaterialApp(home: Editor(newProject())));
    await t.tap(find.text('Templates'));
    await t.pumpAndSettle();
    await t.tap(find.text('Minimal Beige'));
    await t.pumpAndSettle();
    expect(find.text('NEW COLLECTION'), findsOneWidget);
    await t.tap(find.byTooltip('Undo'));
    await t.pumpAndSettle();
    expect(find.text('NEW COLLECTION'), findsNothing);
    await t.tap(find.byTooltip('Redo'));
    await t.pumpAndSettle();
    expect(find.text('NEW COLLECTION'), findsOneWidget);
  });
}
