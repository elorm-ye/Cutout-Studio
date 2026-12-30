import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:cutout_studio/main.dart';
import 'package:cutout_studio/models/project.dart';
import 'package:cutout_studio/models/product_cutout.dart';

import 'dart:io';
import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:cutout_studio/services/project_storage.dart';
import 'package:shadcn_ui/shadcn_ui.dart' show ShadApp;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (scale, rotation, zoomed) in [
    (1.0, 0.0, false),
    (.5, 0.0, false),
    (1.0, pi / 2, false),
    (.7, pi / 4, true),
  ]) {
    testWidgets(
      'drag tracks finger at scale $scale, rotation $rotation, zoom $zoomed',
      (t) async {
        t.view.physicalSize = const Size(360, 760);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final file = File(
          'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png',
        );
        final p = newProject()
          ..canvasWidth = 800
          ..canvasHeight = 1000;
        p.layers.add(
          PosterLayer(
            id: 'shoe',
            type: LayerType.product,
            position: const Offset(400, 500),
            scale: scale,
            rotation: rotation,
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
        // Precision dragging without guides must retain the existing exact
        // finger tracking behavior at every zoom and layer rotation.
        await t.tap(find.byTooltip('Disable alignment snapping'));
        await t.pumpAndSettle();
        if (zoomed) {
          await t.tap(find.byTooltip('Zoom in'));
          await t.pumpAndSettle();
        }
        final image = find.byWidgetPredicate(
          (widget) => widget is Image && widget.width == 250,
        );
        final start = t.getCenter(image);
        final gesture = await t.startGesture(start);
        await gesture.moveBy(const Offset(10, 0));
        await t.pump();
        await gesture.moveBy(const Offset(30, 15));
        await t.pump();
        expect((t.getCenter(image) - start).dx, closeTo(30, 3));
        expect((t.getCenter(image) - start).dy, closeTo(15, 3));
        await gesture.moveBy(const Offset(15, 10));
        await t.pump();
        await gesture.up();
        await t.pumpAndSettle();
        final moved = t.getCenter(image) - start;
        expect(moved.dx, closeTo(45, 3));
        expect(moved.dy, closeTo(25, 3));
        await t.tap(find.byTooltip('Undo'));
        await t.pumpAndSettle();
        expect(t.getCenter(image).dx, closeTo(start.dx, .1));
        expect(t.getCenter(image).dy, closeTo(start.dy, .1));
      },
    );
  }
  testWidgets(
    'refine retains threshold and strokes after reopening and reset',
    (t) async {
      final file = File(
        'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png',
      );
      final calls = <Map<dynamic, dynamic>>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(native, (call) async {
        expect(call.method, 'cut');
        calls.add(call.arguments as Map<dynamic, dynamic>);
        return [file.path, file.path, 96, 96, 0, 0, 96, 96];
      });
      addTearDown(() => messenger.setMockMethodCallHandler(native, null));
      var product = await cut(file.path);
      final project = newProject()
        ..layers.add(
          PosterLayer(
            id: 'shoe',
            type: LayerType.product,
            position: const Offset(540, 540),
            cutout: product,
          ),
        );
      Future<void> open() async {
        await t.tap(find.text('Refine'));
        await t.pumpAndSettle();
      }

      Future<void> apply() async {
        await t.tap(find.text('Apply'));
        await t.pumpAndSettle();
      }

      Future<void> paint(Offset fraction) async {
        final image = find
            .descendant(of: find.byType(Refine), matching: find.byType(Image))
            .first;
        final rect = t.getRect(image);
        await t.tapAt(
          rect.topLeft +
              Offset(rect.width * fraction.dx, rect.height * fraction.dy),
        );
        await t.pumpAndSettle();
      }

      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () async {
                    final result = await Navigator.push<ProductCutout>(
                      context,
                      MaterialPageRoute(builder: (_) => Refine(product)),
                    );
                    if (result != null) {
                      // Simulate editor's JSON snapshot and a reopened saved project.
                      project.layers.single.cutout = result;
                      product = Project.fromJsonString(project.toJsonString())
                          .layers
                          .single
                          .cutout!;
                    }
                  },
                  child: const Text('Refine'),
                );
              },
            ),
          ),
        ),
      );
      await open();
      final threshold = find.byType(Slider).last;
      await t.tapAt(t.getCenter(threshold) + const Offset(60, 0));
      await t.pumpAndSettle();
      final changedThreshold = calls.last['threshold'];
      expect(changedThreshold, isNot(.5));
      await paint(const Offset(.35, .5));
      final firstStroke = List<dynamic>.of(
        (calls.last['strokes'] as List).single as List,
      );
      await apply();
      await open();
      expect(t.widget<Slider>(threshold).value, changedThreshold);
      await t.tap(find.text('Restore'));
      await t.pumpAndSettle();
      await paint(const Offset(.65, .5));
      final strokes = calls.last['strokes'] as List;
      expect(strokes, hasLength(2));
      expect(strokes.first, firstStroke);
      expect((strokes.last as List).last, 1.0);
      expect(calls.last['threshold'], changedThreshold);
      await apply();
      await open();
      await t.tap(find.text('Reset'));
      await t.pumpAndSettle();
      expect(calls.last['strokes'], isEmpty);
      expect(calls.last['threshold'], .5);
      await apply();
      expect(product.maskStrokes, isEmpty);
      expect(product.maskThreshold, .5);
    },
  );
  test(
    'mask state round trips, copies independently and loads legacy projects',
    () async {
      final dir = Directory.systemTemp.createTempSync('mask-history-');
      addTearDown(() => dir.deleteSync(recursive: true));
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (_) async => dir.path);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final points = <List<double>>[
        [12, 25, 4, 0],
      ];
      final product = ProductCutout(
        id: 'shoe',
        originalImage: File('src'),
        cutoutImage: File('png'),
        originalSize: const Size(96, 96),
        cutoutSize: const Size(96, 96),
        productBounds: const Rect.fromLTWH(0, 0, 96, 96),
        maskThreshold: .62,
        maskStrokes: points,
      );
      points.single[0] = 99;
      expect(product.maskStrokes.single.first, 12.0);
      final copy = product.copyWith(cutoutImage: File('adjusted'));
      expect(copy.maskStrokes, product.maskStrokes);
      expect(copy.maskThreshold, .62);
      final p = newProject()
        ..layers.add(
          PosterLayer(
            id: 'shoe',
            type: LayerType.product,
            position: Offset.zero,
            cutout: copy,
          ),
        );
      final storage = ProjectStorage();
      await storage.saveProject(p);
      final loaded = (await ProjectStorage().loadProject(p.id))!
          .layers
          .single
          .cutout!;
      expect(loaded.maskStrokes, product.maskStrokes);
      expect(loaded.maskThreshold, .62);
      final json = product.toJson()
        ..remove('maskThreshold')
        ..remove('maskStrokes');
      final legacy = ProductCutout.fromJson(json);
      expect(legacy.maskThreshold, .5);
      expect(legacy.maskStrokes, isEmpty);
    },
  );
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
      expect(find.byType(AlertDialog), findsNothing);
      final inline = find.byKey(const ValueKey('inline-poster-text'));
      expect(inline, findsOneWidget);
      await t.enterText(inline, 'Gold');
      await tap(find.text('Done'));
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
