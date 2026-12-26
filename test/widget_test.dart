import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:cutout_studio/main.dart';
import 'package:cutout_studio/models/project.dart';
import 'package:cutout_studio/models/product_cutout.dart';

import 'dart:io';

void main() {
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
