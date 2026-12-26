import 'dart:io';
import 'dart:ui' as ui;

import 'package:cutout_studio/main.dart';
import 'package:cutout_studio/models/product_cutout.dart';
import 'package:cutout_studio/services/project_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_ui/shadcn_ui.dart' show ShadApp;

Future<File> makePhoto(Directory dir) async {
  // An opaque blue background, a red foreground, and a transparent
  // corner. The overlay importer must retain all three without AI masking.
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawColor(const Color(0xff164cce), BlendMode.src);
  canvas.drawRect(
    const Rect.fromLTWH(80, 40, 120, 120),
    Paint()..color = const Color(0xfff02830),
  );
  canvas.drawRect(
    const Rect.fromLTWH(280, 180, 20, 20),
    Paint()..blendMode = BlendMode.clear,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(300, 200);
  picture.dispose();
  try {
    final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    return await File('${dir.path}/photo.png').writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  } finally {
    image.dispose();
  }
}

Future<Uint8List> rgba(File file) async {
  final codec = await ui.instantiateImageCodec(await file.readAsBytes());
  try {
    final frame = await codec.getNextFrame();
    try {
      final buffer = (await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      return buffer.buffer.asUint8List(
        buffer.offsetInBytes,
        buffer.lengthInBytes,
      );
    } finally {
      frame.image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  testWidgets(
    'overlay retains complete image and transparency; persists independent layer',
    (t) async {
      final dir = Directory.systemTemp.createTempSync('overlay-pixels-');
      addTearDown(() => dir.deleteSync(recursive: true));
      messenger.setMockMethodCallHandler(pathProvider, (_) async => dir.path);
      addTearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));
      var cutCalls = 0;
      messenger.setMockMethodCallHandler(native, (_) async {
        cutCalls++;
        throw StateError('No native call should be made to import an overlay');
      });
      addTearDown(() => messenger.setMockMethodCallHandler(native, null));

      await t.runAsync(() async {
        final source = await makePhoto(dir);
        final sourcePixels = await rgba(source);
        expect(sourcePixels.sublist(0, 4), [0x16, 0x4c, 0xce, 255]);
        expect(sourcePixels[(199 * 300 + 299) * 4 + 3], 0);
        final image = await loadOverlayImage(source.path);
        expect(image.cutoutSize, const Size(300, 200));
        expect(image.productBounds, const Rect.fromLTWH(0, 0, 300, 200));
        expect(image.originalImage.path, isNot(source.path));
        await source.delete();
        expect(await rgba(image.cutoutImage), sourcePixels);
        expect(cutCalls, 0);

        final product = PosterLayer(
          id: 'product',
          type: LayerType.product,
          position: Offset.zero,
          cutout: image,
        );
        final overlay = PosterLayer(
          id: 'overlay',
          type: LayerType.overlay,
          position: Offset.zero,
          cutout: image,
        );
        final p = newProject()..layers.add(product);
        arrange(p, 0);
        final before = product.toJson();
        addOverlayLayers(p, [overlay]);
        expect(product.toJson(), before);
        expect(p.layers.last, overlay);
        expect(overlay.position, const Offset(540, 540));
        overlay.position = const Offset(100, 150);
        overlay.rotation = .4;
        overlay.scale = .6;
        final copy = overlay.copyWith(id: 'copy');
        expect(copy.type, LayerType.overlay);
        arrange(p, 2);
        applyTemplate(p, 7);
        expect(overlay.position, const Offset(100, 150));
        expect(overlay.rotation, .4);
        expect(overlay.scale, .6);

        final storage = ProjectStorage();
        await storage.saveProject(p);
        final restored = (await ProjectStorage().loadProject(p.id))!;
        final restoredOverlay = restored.layers.firstWhere(
          (l) => l.id == 'overlay',
        );
        expect(restoredOverlay.type, LayerType.overlay);
        expect(restoredOverlay.position, overlay.position);
        expect(restoredOverlay.scale, overlay.scale);
        expect(await rgba(restoredOverlay.cutout!.cutoutImage), sourcePixels);
        expect(LayerType.product.index, 0);
        expect(LayerType.text.index, 1);
      });
    },
  );

  testWidgets('editor overlay import bypasses cut and exposes layer controls', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 760);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final dir = Directory.systemTemp.createTempSync('overlay-editor-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final photo = (await t.runAsync(() => makePhoto(dir)))!;
    messenger.setMockMethodCallHandler(pathProvider, (_) async => dir.path);
    messenger.setMockMethodCallHandler(picker, (call) async {
      expect(call.method, 'pickMultiImage');
      return [photo.path];
    });
    final nativeCalls = <String>[];
    messenger.setMockMethodCallHandler(native, (call) async {
      nativeCalls.add(call.method);
      throw StateError('Unexpected native call: ${call.method}');
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(pathProvider, null);
      messenger.setMockMethodCallHandler(picker, null);
      messenger.setMockMethodCallHandler(native, null);
    });

    await t.pumpWidget(MaterialApp(home: Editor(newProject())));
    await t.pumpAndSettle();
    final button = find.text('Overlay');
    await t.ensureVisible(button);
    await t.tap(button);
    await t.pump();

    // Allow the picker, file IO and image decoder to complete independently
    // of the test clock.
    for (int i = 0; i < 100 && find.text('Overlay 1').evaluate().isEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await t.pump(const Duration(milliseconds: 20));
    }
    await t.pumpAndSettle();
    expect(nativeCalls, isEmpty);
    expect(find.text('Overlay 1'), findsOneWidget);
    expect(find.byTooltip('Duplicate'), findsOneWidget);
    expect(find.byTooltip('Delete'), findsOneWidget);
    final image = find.byWidgetPredicate((w) => w is Image && w.width == 300);
    expect(image, findsOneWidget);

    await t.tap(find.byTooltip('Duplicate'));
    await t.pumpAndSettle();
    expect(image, findsNWidgets(2));
    await t.tap(find.byTooltip('Undo'));
    await t.pumpAndSettle();
    expect(image, findsOneWidget);
    await t.tap(image);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Export'));
    await t.pumpAndSettle();
    expect(find.text('Overlay PNG'), findsOneWidget);
    expect(find.text('Cutout PNG'), findsNothing);
  });

  testWidgets(
    'a recovered overlay import never falls back to automatic cutout',
    (t) async {
      t.view.physicalSize = const Size(360, 760);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final dir = Directory.systemTemp.createTempSync('overlay-recover-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final photo = (await t.runAsync(() => makePhoto(dir)))!;
      final marker = File('${dir.path}/pending_import_kind')
        ..writeAsStringSync('overlay');
      messenger.setMockMethodCallHandler(pathProvider, (_) async => dir.path);
      messenger.setMockMethodCallHandler(picker, (call) async {
        expect(call.method, 'retrieve');
        return {
          'path': photo.path,
          'pathList': [photo.path],
          'type': 'image',
        };
      });
      final nativeCalls = <String>[];
      messenger.setMockMethodCallHandler(native, (call) async {
        nativeCalls.add(call.method);
        throw StateError('Recovered overlay should not call native cut');
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(pathProvider, null);
        messenger.setMockMethodCallHandler(picker, null);
        messenger.setMockMethodCallHandler(native, null);
      });
      await t.pumpWidget(const ShadApp(home: Home()));
      for (int i = 0; i < 100 && find.byType(Editor).evaluate().isEmpty; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await t.pump(const Duration(milliseconds: 20));
      }
      await t.pumpAndSettle();
      expect(find.byType(Editor), findsOneWidget);
      expect(nativeCalls, isEmpty);
      expect(marker.existsSync(), isFalse);
      await t.tap(find.text('Assets').first);
      await t.pumpAndSettle();
      expect(find.text('Overlay 1'), findsOneWidget);
      expect(find.text('Original background kept'), findsOneWidget);
    },
  );
}
