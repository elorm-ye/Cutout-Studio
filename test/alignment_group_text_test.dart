import 'dart:io';
import 'package:cutout_studio/main.dart';
import 'package:cutout_studio/models/product_cutout.dart';
import 'package:cutout_studio/models/project.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('smart guides snap closest peer edges and centers; ignore distant objects', () {
    final result = alignmentSnap(
      const Rect.fromLTWH(103, 205, 50, 50),
      [const Rect.fromLTWH(100, 200, 50, 50)],
      const Size(1080, 1080), 6,
    );
    expect(result.delta, const Offset(-3, -5));
    expect(result.x, 100);
    expect(result.y, 200);
    final far = alignmentSnap(const Rect.fromLTWH(300,300,50,50),
      [const Rect.fromLTWH(100,200,50,50)], const Size(1080,1080), 6);
    expect(far.delta, Offset.zero);
    expect(far.x, isNull);
    expect(far.y, isNull);
  });

  test('group membership is additive and older projects without groups load unchanged', () {
    final p = newProject();
    final first = PosterLayer(id:'a', type:LayerType.overlay, position:const Offset(100,200));
    final second = PosterLayer(id:'b', type:LayerType.product, position:const Offset(300,200));
    p.layers.addAll([first,second]);
    final older = p.toJsonString();
    expect(older.contains('groupId'), isFalse);
    final restoredOld = Project.fromJsonString(older);
    expect(restoredOld.layers.every((l) => l.groupId == null), isTrue);
    first.groupId = second.groupId = 'g';
    final copy = Project.fromJsonString(p.toJsonString());
    expect(copy.layers.map((l) => l.groupId), ['g','g']);
    expect(copy.layers.map((l) => l.position), [first.position, second.position]);
  });

  testWidgets('inline text autofocus, edit/cancel, proportional resize anchored at center, undo',
      (t) async {
    t.view.physicalSize = const Size(390, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Editor(newProject())));
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.tap(f.first);
      await t.pumpAndSettle();
    }
    await tap(find.byTooltip('Add text'));
    final inline = find.byKey(const ValueKey('inline-poster-text'));
    expect(inline, findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(t.widget<TextField>(inline).focusNode!.hasFocus, isTrue);
    await t.enterText(inline, 'Symmetry');
    await tap(find.text('Done'));
    final artText = find.text('Symmetry');
    expect(artText, findsOneWidget);
    final center = t.getCenter(artText);
    final width = t.getSize(artText).width;
    final handle = find.byKey(const ValueKey('text-resize-3'));
    expect(handle, findsOneWidget);
    final oldHandle = t.getCenter(handle);
    final resize = await t.startGesture(oldHandle);
    await resize.moveBy(const Offset(13, 6));
    await t.pump();
    await resize.moveBy(const Offset(12, 6));
    await t.pump();
    await resize.up();
    await t.pumpAndSettle();
    expect((t.getCenter(artText)-center).distance, lessThan(1));
    expect((t.getCenter(handle)-center).distance, greaterThan((oldHandle-center).distance));
    expect(t.getSize(artText).width, width);
    await tap(find.byTooltip('Undo'));
    await tap(artText);
    await tap(find.byTooltip('Edit text'));
    await t.enterText(inline, 'Discard me');
    await tap(find.text('Cancel'));
    expect(find.text('Symmetry'), findsOneWidget);
    expect(find.text('Discard me'), findsNothing);
  });

  testWidgets('select two images, group, move together, ungroup and undo', (t) async {
    t.view.physicalSize = const Size(390, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    // A tiny valid PNG file is sufficient for the actual canvas image gestures.
    final dir = Directory.systemTemp.createTempSync('group-test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/fixture.png');
    // 1 x 1 PNG; the editable layer's model supplies working size.
    file.writeAsBytesSync(const [
      137,80,78,71,13,10,26,10,0,0,0,13,73,72,68,82,0,0,0,1,0,0,0,1,8,6,0,0,0,31,21,196,137,
      0,0,0,13,73,68,65,84,120,156,99,248,47,215,244,31,0,6,94,2,159,35,150,62,24,0,0,0,0,73,69,78,68,174,66,96,130,
    ]);
    ProductCutout image(String id) => ProductCutout(
      id:id, originalImage:file, cutoutImage:file, originalSize:const Size(120,120),
      cutoutSize:const Size(120,120), productBounds:const Rect.fromLTWH(0,0,120,120),
    );
    final p = newProject()..layers.addAll([
      PosterLayer(id:'a', type:LayerType.overlay, position:const Offset(270,400), cutout:image('a')),
      PosterLayer(id:'b', type:LayerType.product, position:const Offset(730,400), cutout:image('b')),
    ]);
    await t.pumpWidget(MaterialApp(home:Editor(p)));
    await t.pumpAndSettle();
    final images = find.byWidgetPredicate((w) => w is Image && w.width == 120);
    expect(images, findsNWidgets(2));
    Future<void> tap(Finder f) async { await t.tap(f); await t.pumpAndSettle(); }
    // Default smart guides actually magnetize a layer to its peer on canvas.
    final initialFirst = t.getCenter(images.at(0));
    final peer = t.getCenter(images.at(1));
    final aligning = await t.startGesture(initialFirst);
    await aligning.moveBy(const Offset(10,0));
    await t.pump();
    await aligning.moveBy(const Offset(35,4));
    await t.pump();
    expect(find.byKey(const ValueKey('alignment-guide-y')), findsOneWidget);
    await aligning.up();
    await t.pumpAndSettle();
    expect(t.getCenter(images.at(0)).dx, greaterThan(initialFirst.dx + 20));
    expect(t.getCenter(images.at(0)).dy, closeTo(peer.dy, .5));
    await tap(find.byTooltip('Clear selection'));
    await tap(find.byTooltip('Select multiple'));
    await tap(images.at(0));
    await tap(images.at(1));
    expect(find.text('2 selected'), findsOneWidget);
    await tap(find.text('Group'));
    expect(find.text('2 grouped'), findsOneWidget);
    final first = t.getCenter(images.at(0)), second = t.getCenter(images.at(1));
    await t.drag(images.at(0), const Offset(35,50));
    await t.pumpAndSettle();
    final a = t.getCenter(images.at(0))-first, b = t.getCenter(images.at(1))-second;
    expect(a.distance, greaterThan(20));
    expect((a-b).distance, lessThan(.2));
    await tap(find.byTooltip('Ungroup'));
    await tap(images.at(0));
    expect(find.text('2 grouped'), findsNothing);
    await tap(find.byTooltip('Undo'));
    await tap(images.at(1));
    expect(find.text('2 grouped'), findsOneWidget);
  });
}
