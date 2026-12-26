import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:cutout_studio/main.dart';
import 'package:cutout_studio/models/project.dart';
import 'package:cutout_studio/models/product_cutout.dart';

import 'dart:io';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:cutout_studio/services/project_storage.dart';
import 'package:shadcn_ui/shadcn_ui.dart' show ShadApp;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('dragging a cutout tracks the finger on a portrait phone', (t) async {
    t.view.physicalSize = const Size(360, 760);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final file = File('android/app/src/main/res/mipmap-xhdpi/ic_launcher.png');
    final p = newProject()
      ..canvasWidth = 800
      ..canvasHeight = 1000;
    p.layers.add(
      PosterLayer(
        id: 'shoe',
        type: LayerType.product,
        position: const Offset(400, 500),
        cutout: ProductCutout(
          id: 'shoe',
          originalImage: file,
          cutoutImage: file,
          originalSize: const Size(250, 250),
          cutoutSize: const Size(250, 250),
          productBounds: const Rect.fromLTWH(0, 0, 250, 250),
        ),
      ),
    );
    await t.pumpWidget(MaterialApp(home: Editor(p)));
    await t.pumpAndSettle();
    final image = find.byWidgetPredicate(
      (widget) => widget is Image && widget.width == 250,
    );
    final start = t.getCenter(image);
    final gesture = await t.startGesture(start);
    await gesture.moveBy(const Offset(10, 0));
    await t.pump();
    await gesture.moveBy(const Offset(30, 0));
    await t.pump();
    await gesture.up();
    await t.pumpAndSettle();
    expect(t.getCenter(image).dx - start.dx, closeTo(30, 3));
  });
  testWidgets(
    'mobile studio switches panels and loads an editable portrait design',
    (t) async {
      t.view.physicalSize = const Size(360, 760);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ShadApp(
          themeMode: ThemeMode.dark,
          materialThemeBuilder: (_, _) => studioTheme(),
          home: Editor(
            newProject()
              ..canvasWidth = 800
              ..canvasHeight = 1000,
          ),
        ),
      );
      Future<void> tap(String label) async {
        await t.tap(find.text(label).first);
        await t.pumpAndSettle();
      }

      await tap('Assets');
      await tap('Streetwear');
      expect(find.text('AFTER HOURS'), findsOneWidget);
      expect(find.text('GHC 250'), findsOneWidget);
      await tap('Inspector');
      expect(find.text('Poster'), findsOneWidget);
      await t.tap(find.text('Canvas').first);
      await t.pumpAndSettle();
      expect(find.text('Ready to edit'), findsOneWidget);
      await t.tap(find.byTooltip('Export'));
      await t.pumpAndSettle();
      expect(find.text('PNG'), findsOneWidget);
    },
  );
  testWidgets('wide studio keeps assets and properties next to the artboard', (
    t,
  ) async {
    t.view.physicalSize = const Size(1180, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ShadApp(
        themeMode: ThemeMode.dark,
        materialThemeBuilder: (_, _) => studioTheme(),
        home: Editor(newProject()),
      ),
    );
    expect(find.text('PRODUCTS'), findsOneWidget);
    expect(find.text('PROPERTIES'), findsOneWidget);
    expect(find.text('ARTBOARD 01'), findsOneWidget);
  });
  testWidgets('open the offline home, library and settings', (t) async {
    final dir = Directory.systemTemp.createTempSync('home-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const picker = MethodChannel('plugins.flutter.io/image_picker');
    final recovered = Completer<void>();
    messenger.setMockMethodCallHandler(picker, (_) async {
      recovered.complete();
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    messenger.setMockMethodCallHandler(channel, (_) async => dir.path);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await t.runAsync(() => store.saveProject(newProject()..name = 'Saved'));
    await t.pumpWidget(const ShadApp(home: Home()));
    // File IO uses the real event loop, widget callbacks use the test clock.
    for (int i = 0; i < 20 && !recovered.isCompleted; i++) {
      await t.runAsync(store.listProjects);
      await t.pump();
    }
    expect(recovered.isCompleted, isTrue);
    await t.pumpAndSettle();
    expect(find.text('Create New Poster'), findsOneWidget);
    await t.tap(find.text('My Projects'));
    await t.pumpAndSettle();
    await t.tap(find.text('Settings'));
    await t.pumpAndSettle();
    expect(find.text('Offline processing'), findsOneWidget);
  });
  testWidgets(
    'batch results enter layers and support transform, brush and export options',
    (t) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final file = File(
        'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png',
      );
      messenger.setMockMethodCallHandler(native, (call) async {
        switch (call.method) {
          case 'adjust':
            return file.path;
          case 'cut':
            return [file.path, file.path, 96, 96, 0, 0, 96, 96];
        }
        throw StateError(call.method);
      });
      addTearDown(() => messenger.setMockMethodCallHandler(native, null));
      final p = newProject();
      for (int i = 0; i < 2; i++) {
        final product = await cut(file.path);
        p.layers.add(
          PosterLayer(
            id: '$i',
            type: LayerType.product,
            position: Offset.zero,
            cutout: product,
          ),
        );
      }
      arrange(p, 0);
      await t.pumpWidget(MaterialApp(home: Editor(p)));
      await t.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f.first);
        await t.pumpAndSettle();
        await t.tap(f.first);
        await t.pumpAndSettle();
      }

      await tap(find.text('Layers'));
      await tap(find.byTooltip('Backward'));
      await tap(find.text('Product 1'));
      await tap(find.text('Inspector'));
      expect(find.text('Brightness'), findsOneWidget);
      await tap(find.text('Canvas'));
      await tap(find.text('Transform'));
      await tap(find.byType(Slider));
      await tap(find.text('Done'));
      await tap(find.byTooltip('Center'));
      await tap(find.text('Refine'));
      final mask = find.descendant(
        of: find.byType(Refine),
        matching: find.byType(Image),
      );
      expect(
        t.widgetList<Image>(mask).map((im) => im.fit),
        everyElement(BoxFit.fill),
      );
      await tap(find.text('Restore'));
      await tap(find.text('Reset'));
      await tap(find.text('Apply'));
      await tap(find.text('Adjust'));
      await tap(find.text('Apply adjustments'));
      await tap(find.byTooltip('Export'));
      expect(find.text('Cutout PNG'), findsOneWidget);
      expect(find.text('PNG'), findsOneWidget);
      expect(find.text('JPG'), findsOneWidget);
    },
  );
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
      await tap(find.text('1:1 Square'));
      await tap(find.text('Instagram Story'));
      expect(find.text('1080 × 1920'), findsOneWidget);
      await tap(find.text('9:16 Story'));
      await tap(find.text('Custom'));
      await t.enterText(find.byType(TextFormField), '900 x 1200');
      await tap(find.text('Apply'));
      expect(find.text('900 × 1200'), findsOneWidget);
      final gold = find.text('Gold');
      final origin = t.getCenter(gold);
      await t.drag(gold, const Offset(60, 70));
      await t.pumpAndSettle();
      expect(t.getCenter(gold).dy, greaterThan(origin.dy));
      await tap(find.byTooltip('Undo'));
      expect(t.getCenter(gold).dy, closeTo(origin.dy, .01));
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
