import 'dart:io';
import 'package:cutout_studio/main.dart';
import 'package:cutout_studio/models/product_cutout.dart';
import 'package:cutout_studio/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('expanded palette and exact six-digit HEX parsing', () {
    expect(kPaletteColors.length, greaterThanOrEqualTo(45));
    expect(kPaletteColors.map((c) => c.color.toARGB32()).toSet().length, kPaletteColors.length);
    expect(parsePosterColor('#1234AB'), const Color(0xff1234ab));
    expect(parsePosterColor('abcdef'), const Color(0xffabcdef));
    expect(parsePosterColor('abc'), isNull);
    expect(parsePosterColor('ZZ0000'), isNull);
    expect(posterColorHex(const Color(0xff1234ab)), '#1234AB');
  });

  testWidgets('eyedropper reads exact painted pixel and rejects transparent or outside areas', (t) async {
    final key = GlobalKey();
    await t.pumpWidget(MaterialApp(home: Center(
      child: PosterCapture(key: key, child: SizedBox(width: 60, height: 40, child: Row(
        children: const [
          SizedBox(width: 20, height: 40, child: ColoredBox(color: Color(0xff12abef))),
          SizedBox(width: 20, height: 40, child: ColoredBox(color: Color(0xffdf2147))),
          SizedBox(width: 20, height: 40),
        ],
      ))),
    )));
    final render = key.currentContext!.findRenderObject() as RenderPosterCapture;
    await t.runAsync(() async {
      expect(await render.sampleColor(const Offset(10, 20)), const Color(0xff12abef));
      expect(await render.sampleColor(const Offset(30, 20)), const Color(0xffdf2147));
      expect(await render.sampleColor(const Offset(50, 20)), isNull);
      expect(await render.sampleColor(const Offset(60, 20)), isNull);
    });
  });

  testWidgets('background custom HEX, cancellation and undo; wider colour palette', (t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Editor(newProject())));
    await t.pumpAndSettle();

    Future<void> tap(Finder f) async {
      await t.ensureVisible(f.first);
      await t.pumpAndSettle();
      await t.tap(f.first);
      await t.pumpAndSettle();
    }
    Color background() => t.widget<ColoredBox>(find.descendant(
      of: find.byType(PosterCapture), matching: find.byType(ColoredBox),
    ).first).color;
    final original = background();
    await tap(find.text('Background'));
    await tap(find.byTooltip('Royal Blue'));
    expect(background(), const Color(0xff2563eb));
    await tap(find.text('Custom colour'));
    final field = find.byKey(const ValueKey('colour-hex'));
    await t.enterText(field, '#1234AB');
    await t.pump();
    await tap(find.text('Apply colour'));
    await tap(find.text('Done'));
    expect(background(), const Color(0xff1234ab));
    await tap(find.byTooltip('Undo'));
    expect(background(), original);

    await tap(find.text('Background'));
    await tap(find.text('Custom colour'));
    await t.enterText(field, 'xyz');
    await t.pump();
    expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Apply colour')).onPressed, isNull);
    await tap(find.text('Cancel'));
    await tap(find.text('Done'));
    expect(background(), original);
  });

  testWidgets('actual poster eyedropper samples an image for background and text, with undo', (t) async {
    t.view.physicalSize = const Size(390, 820);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final dir = Directory.systemTemp.createTempSync('colour-test');
    addTearDown(() => dir.deleteSync(recursive: true));
    // Solid opaque magenta image; test samples the actual rendered pixel.
    final file = File('${dir.path}/sample.png')..writeAsBytesSync(const [
      137,80,78,71,13,10,26,10,0,0,0,13,73,72,68,82,0,0,0,1,0,0,0,1,8,6,0,0,0,31,21,196,137,
      0,0,0,13,73,68,65,84,120,156,99,248,47,215,244,31,0,6,94,2,159,35,150,62,24,
      0,0,0,0,73,69,78,68,174,66,96,130,
    ]);
    final img = ProductCutout(id:'img', originalImage:file, cutoutImage:file,
      originalSize:const Size(1,1), cutoutSize:const Size(240,240),
      productBounds:const Rect.fromLTWH(0,0,1,1));
    final p = newProject()..backgroundColor=const Color(0xff345678)
      ..layers.addAll([
        PosterLayer(id:'img', type:LayerType.overlay, position:const Offset(270,300), cutout:img),
        PosterLayer(id:'label', type:LayerType.text, position:const Offset(540,780),
          text:'Colour sample', fontSize:60, textColor:Colors.white),
      ]);
    await t.pumpWidget(MaterialApp(home: Editor(p)));
    await t.pumpAndSettle();
    final image = find.byWidgetPredicate((w) => w is Image && w.width == 240);
    final raw = find.descendant(of: image, matching: find.byType(RawImage));
    for (var i = 0; i < 100; i++) {
      if (raw.evaluate().isNotEmpty && t.widget<RawImage>(raw.first).image != null) break;
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(t.widget<RawImage>(raw.first).image, isNotNull);
    await t.pumpAndSettle();
    final target = find.byKey(const ValueKey('poster-eyedropper-target'));
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f.first);
      await t.pumpAndSettle();
      await t.tap(f.first);
      await t.pumpAndSettle();
    }
    Future<void> sampleImage() async {
      expect(target, findsOneWidget);
      final boundary = t.renderObject<RenderPosterCapture>(find.byType(PosterCapture));
      final global = t.getCenter(image);
      // Prove the visible image is painted at this exact artboard pixel.
      final local = boundary.globalToLocal(global);
      expect(local.dx, closeTo(270, 1));
      expect(local.dy, closeTo(300, 1));
      await t.runAsync(() async {
        expect(await boundary.sampleColor(local), const Color(0xffff1e82));
      });
      await t.tapAt(global);
      await t.pump();
      for (var i = 0; i < 100 && target.evaluate().isNotEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await t.pump(const Duration(milliseconds: 20));
      }
      await t.pumpAndSettle();
      expect(target, findsNothing);
    }
    Color background() => t.widget<ColoredBox>(find.descendant(
      of: find.byType(PosterCapture), matching: find.byType(ColoredBox),
    ).first).color;
    await tap(find.text('Background'));
    await tap(find.text('Eyedropper'));
    await sampleImage();
    expect(background(), const Color(0xffff1e82));
    await tap(find.byTooltip('Undo'));
    expect(background(), const Color(0xff345678));
    await tap(find.text('Colour sample'));
    await tap(find.text('Text'));
    await tap(find.text('Eyedropper'));
    await sampleImage();
    expect(t.widget<Text>(find.text('Colour sample')).style!.color, const Color(0xffff1e82));
    await tap(find.byTooltip('Undo'));
    expect(t.widget<Text>(find.text('Colour sample')).style!.color, Colors.white);
  });
}
