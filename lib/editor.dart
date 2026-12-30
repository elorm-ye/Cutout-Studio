part of 'main.dart';

void arrange(Project p, int mode) {
  p.layout = mode;
  final products = p.layers
      .where((l) => l.type == LayerType.product && l.cutout != null && l.groupId == null)
      .toList();
  if (products.isEmpty) return;
  final w = p.canvasWidth.toDouble(), h = p.canvasHeight.toDouble();
  final pad = min(w, h) * p.margin;
  final gap = min(w, h) * p.gap;
  final reserved = p.style >= 0;
  final area = Rect.fromLTRB(
    pad,
    pad +
        (p.style == 7
            ? h * .265
            : reserved
            ? h * .15
            : 0),
    w - pad,
    h - pad - (reserved ? h * .11 : 0),
  );
  final count = products.length;
  double score = -1;
  int best = 1;
  for (int cols = 1; cols <= count; cols++) {
    final rows = (count / cols).ceil();
    final cellW = (area.width + gap) / cols - gap,
        cellH = (area.height + gap) / rows - gap;
    if (min(cellW, cellH) <= 0) continue;
    double value = 0;
    for (final l in products) {
      final s = l.cutout!.cutoutSize;
      value +=
          min(cellW / s.width, cellH / s.height) * sqrt(s.width * s.height);
    }
    if (value > score) {
      score = value;
      best = cols;
    }
  }
  final cols = mode == 1
      ? max(1, best - 1)
      : mode == 2
      ? min(count, best + 1)
      : best;
  final rows = (count / cols).ceil();
  final cw = area.width / cols, ch = area.height / rows;
  for (int i = 0; i < count; i++) {
    final row = i ~/ cols, n = min(cols, count - row * cols);
    final l = products[i], s = l.cutout!.cutoutSize;
    l.position = Offset(
      w / 2 + (i % cols - (n - 1) / 2) * cw,
      area.top + (row + .5) * ch,
    );
    l.rotation = 0;
    l.scale = min(
      (cw - min(cw * .4, gap)) / s.width,
      (ch - min(ch * .4, gap)) / s.height,
    );
  }
}

/// Append independent overlays above the existing art without reflowing products.
void addOverlayLayers(Project p, List<PosterLayer> items) {
  final w = p.canvasWidth.toDouble(), h = p.canvasHeight.toDouble();
  for (final (i, l) in items.indexed) {
    final size = l.cutout!.cutoutSize;
    // Fit a useful initial size while keeping the complete image visible.
    l.scale = min(1.0, min(w * .4 / size.width, h * .4 / size.height));
    final shift = min(i * 24.0, min(w, h) * .12);
    l.position = Offset(w / 2 + shift, h / 2 + shift);
    p.layers.add(l);
  }
}

String imageLayerLabel(Project p, PosterLayer l) =>
    '${l.type == LayerType.overlay ? 'Overlay' : 'Product'} ${p.layers.indexOf(l) + 1}';

class Paper extends CustomPainter {
  final int texture;
  Paper(this.texture);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x13000000);
    final rand = Random(42);
    final step = size.shortestSide / 32;
    if (texture == 1) {
      for (int i = 0; i < 9000; i++) {
        canvas.drawCircle(
          Offset(
            rand.nextDouble() * size.width,
            rand.nextDouble() * size.height,
          ),
          step / 30,
          paint,
        );
      }
    } else if (texture == 2) {
      for (double y = 0; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
      for (double x = 0; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
    } else if (texture == 3) {
      canvas.drawRect(
        (Offset.zero & size).deflate(step),
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = step * .08
          ..color = const Color(0x998f805d),
      );
    } else {
      for (double y = 0; y < size.height; y += step) {
        for (double x = 0; x < size.width; x += step) {
          if (((x / step).round() + (y / step).round()).isEven) {
            canvas.drawRect(Rect.fromLTWH(x, y, step, step), paint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(Paper old) => old.texture != texture;
}

/// Artboard geometry shared by guides, group transforms and canvas handles.
double textLayerWidth(Project p, PosterLayer l) =>
    p.canvasWidth * (p.style == 7 ? switch (l.id) {
      'caption0' || 'caption4' || 'caption5' => .48,
      'caption1' => .19,
      'caption6' => .26,
      _ => .88,
    } : .88);

TextStyle layerTextStyle(PosterLayer l) => TextStyle(
  fontFamily: l.fontFamily, fontSize: l.fontSize, color: l.textColor,
  fontWeight: l.fontWeight, letterSpacing: l.letterSpacing, height: 1.15,
);

Size layerSize(Project p, PosterLayer l) {
  if (l.cutout != null) return l.cutout!.cutoutSize;
  final width = textLayerWidth(p, l);
  final painter = TextPainter(
    text: TextSpan(text: l.text.isEmpty ? ' ' : l.text, style: layerTextStyle(l)),
    textAlign: l.textAlign, textDirection: TextDirection.ltr,
    textScaler: TextScaler.noScaling,
  )..layout(minWidth: width, maxWidth: width);
  final result = painter.size;
  painter.dispose();
  return result;
}

Offset rotateOffset(Offset o, double a) =>
    Offset(o.dx * cos(a) - o.dy * sin(a), o.dx * sin(a) + o.dy * cos(a));

List<Offset> layerCorners(Project p, PosterLayer l) {
  final size = layerSize(p, l);
  return [
    for (final x in [-.5, .5])
      for (final y in [-.5, .5])
        l.position + rotateOffset(Offset(size.width * x, size.height * y) * l.scale, l.rotation),
  ];
}

Rect selectionBounds(Project p, Iterable<PosterLayer> layers) {
  final points = layers.expand((l) => layerCorners(p, l)).toList();
  if (points.isEmpty) return Rect.zero;
  return Rect.fromLTRB(
    points.map((o) => o.dx).reduce(min), points.map((o) => o.dy).reduce(min),
    points.map((o) => o.dx).reduce(max), points.map((o) => o.dy).reduce(max),
  );
}

/// Snap matching edges and centers to peers or the artboard. Distances are
/// measured in artboard pixels; the caller converts the screen tolerance.
({Offset delta, double? x, double? y}) alignmentSnap(
  Rect moving, Iterable<Rect> peers, Size canvas, double tolerance,
) {
  final xs = <double>[0, canvas.width / 2, canvas.width];
  final ys = <double>[0, canvas.height / 2, canvas.height];
  for (final r in peers) {
    xs.addAll([r.left, r.center.dx, r.right]);
    ys.addAll([r.top, r.center.dy, r.bottom]);
  }
  (double, double?) snap(List<double> source, List<double> targets) {
    var best = tolerance + .000001;
    double offset = 0;
    double? guide;
    for (final a in source) {
      for (final b in targets) {
        final distance = (a-b).abs();
        if (distance < best) { best = distance; offset = b-a; guide = b; }
      }
    }
    return (offset, guide);
  }
  final x = snap([moving.left, moving.center.dx, moving.right], xs);
  final y = snap([moving.top, moving.center.dy, moving.bottom], ys);
  return (delta: Offset(x.$1, y.$1), x: x.$2, y: y.$2);
}

Widget art(
  Project p, {
  bool thumbnail = false,
  String? selected,
  Set<String> selectionIds = const {},
  Color selectionColor = const Color(0xff4da981),
  void Function(PosterLayer)? select,
  void Function(PosterLayer)? editText,
  String? editingTextId,
  TextEditingController? textController,
  FocusNode? textFocus,
  void Function(PosterLayer, ScaleStartDetails)? start,
  void Function(ScaleUpdateDetails)? update,
  VoidCallback? end,
}) {
  final w = p.canvasWidth.toDouble(), h = p.canvasHeight.toDouble();
  return SizedBox(
    width: w,
    height: h,
    child: ColoredBox(
      color: p.backgroundColor,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          if (p.texture != 0)
            Positioned.fill(child: CustomPaint(painter: Paper(p.texture))),
          if (p.style == 7)
            Positioned(
              top: h * .86,
              left: w * .065,
              right: w * .065,
              child: ColoredBox(
                color: const Color(0xff514b40),
                child: SizedBox(height: w * .002),
              ),
            ),
          for (final l in p.layers)
            Positioned(
              left: l.position.dx,
              top: l.position.dy,
              child: FractionalTranslation(
                translation: const Offset(-.5, -.5),
                child: Transform.rotate(
                  angle: l.rotation,
                  child: Transform.scale(
                    scale: l.scale,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: editingTextId != null ? null : () => select?.call(l),
                      onDoubleTap: editingTextId == null && editText != null && selected == l.id && l.type == LayerType.text ? () => editText(l) : null,
                      onScaleStart: start == null ? null : (d) => start(l, d),
                      onScaleUpdate: update,
                      onScaleEnd: (_) => end?.call(),
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          border: selected == l.id || selectionIds.contains(l.id)
                              ? Border.all(
                                  color: selectionColor,
                                  width: 4 / l.scale,
                                )
                              : null,
                        ),
                        child: l.cutout != null
                            ? Image.file(
                                l.cutout!.cutoutImage,
                                cacheWidth: thumbnail ? 128 : null,
                                fit: BoxFit.fill,
                                width: l.cutout!.cutoutSize.width,
                                height: l.cutout!.cutoutSize.height,
                                filterQuality: FilterQuality.high,
                                errorBuilder: (_, _, _) =>
                                    const Icon(Icons.broken_image),
                              )
                            : SizedBox(
                                width: textLayerWidth(p, l),
                                child: editingTextId == l.id && textController != null
                                    ? TextField(
                                        key: const ValueKey('inline-poster-text'),
                                        controller: textController,
                                        focusNode: textFocus,
                                        style: layerTextStyle(l),
                                        textAlign: l.textAlign,
                                        minLines: 1,
                                        maxLines: null,
                                        textInputAction: TextInputAction.newline,
                                        keyboardType: TextInputType.multiline,
                                        decoration: const InputDecoration(
                                          isCollapsed: true,
                                          contentPadding: EdgeInsets.zero,
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          filled: false,
                                        ),
                                      )
                                    : Text(l.text, textScaler: TextScaler.noScaling,
                                        textAlign: l.textAlign, style: layerTextStyle(l)),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Same export repaint boundary, with a tiny exact-pixel readback for the
/// eyedropper. The crop excludes editor chrome and does not allocate a
/// full-size poster screenshot, even for a 12-megapixel project.
class PosterCapture extends RepaintBoundary {
  const PosterCapture({super.key, required super.child});

  @override
  RenderPosterCapture createRenderObject(BuildContext context) =>
      RenderPosterCapture();
}

class RenderPosterCapture extends RenderRepaintBoundary {
  Future<Color?> sampleColor(Offset point) async {
    if (!(Offset.zero & size).contains(point)) return null;
    final offsetLayer = layer;
    if (offsetLayer is! OffsetLayer) return null;
    final pixel = await offsetLayer.toImage(
      Rect.fromLTWH(point.dx.floorToDouble(), point.dy.floorToDouble(), 1, 1),
      pixelRatio: 1,
    );
    try {
      final bytes = await pixel.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      if (bytes == null || bytes.lengthInBytes < 4 || bytes.getUint8(3) == 0) return null;
      // Colour tools apply opaque paint; transparency remains the separate swatch.
      return Color.fromARGB(255, bytes.getUint8(0), bytes.getUint8(1), bytes.getUint8(2));
    } finally {
      pixel.dispose();
    }
  }
}

class Editor extends StatefulWidget {
  final Project initial;
  const Editor(this.initial, {super.key});
  @override
  State<Editor> createState() => _Editor();
}

class _Editor extends State<Editor> {
  int panel = 1;
  bool dots = true;
  void zoomBy(double step) {
    final now = zoom.value.getMaxScaleOnAxis();
    final scale = (now + step).clamp(1.0, 6.0);
    final size = viewer.currentContext?.size ?? Size.zero;
    setState(
      () => zoom.value = Matrix4.identity()
        ..translateByDouble(
          size.width * (1 - scale) / 2,
          size.height * (1 - scale) / 2,
          0,
          1,
        )
        ..scaleByDouble(scale, scale, 1, 1),
    );
  }

  final viewer = GlobalKey();
  void rebuild(VoidCallback fn) => setState(fn);
  late Project p = Project.fromJsonString(widget.initial.toJsonString());
  String? selected;
  PosterLayer? get layer => p.layers.where((l) => l.id == selected).firstOrNull;
  final chosen = <String>{};
  bool multiSelect = false, snapEnabled = true;
  Set<String> get selectionIds {
    if (multiSelect) return chosen;
    final l = layer;
    if (l == null) return const {};
    return l.groupId == null ? {l.id} : {
      for (final item in p.layers) if (item.groupId == l.groupId) item.id,
    };
  }
  List<PosterLayer> get activeLayers {
    final ids = selectionIds;
    return p.layers.where((l) => ids.contains(l.id)).toList();
  }
  final undo = <String>[], redo = <String>[];
  final textController = TextEditingController();
  final textFocus = FocusNode();
  String? editingTextId, beforeTextEdit;
  bool get textEditing => editingTextId != null;
  // Empty ID denotes the background; otherwise use the selected text ID.
  String? colorPickTarget;
  bool get pickingColor => colorPickTarget != null;
  bool colorSampling = false;
  int colorPickGeneration = 0;

  void startColorPick(String target) {
    setState(() {
      colorPickGeneration++;
      colorPickTarget = target;
      colorSampling = false;
      preview = false;
      pan = false;
      panel = 1;
    });
  }

  void cancelColorPick() {
    setState(() {
      colorPickGeneration++;
      colorPickTarget = null;
      colorSampling = false;
    });
  }

  Future<void> pickColorAt(Offset globalPosition) async {
    final target = colorPickTarget;
    if (target == null || colorSampling) return;
    final generation = colorPickGeneration;
    setState(() => colorSampling = true);
    try {
      // Ensure the exact rendered image is decoded instead of picking its
      // temporary empty or error placeholder. Existing images are cached.
      for (final item in p.layers) {
        if (!mounted || generation != colorPickGeneration) return;
        if (item.cutout == null) continue;
        Object? failure;
        await precacheImage(FileImage(item.cutout!.cutoutImage), context,
            onError: (e, _) => failure = e);
        if (failure != null) throw StateError('Image not ready');
      }
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || generation != colorPickGeneration) return;
      final boundary = capture.currentContext?.findRenderObject() as RenderPosterCapture?;
      // Map through the boundary itself, accounting for the viewer's
      // aspect-fit, zoom, pan and system/keyboard insets.
      final color = boundary == null ? null :
          await boundary.sampleColor(boundary.globalToLocal(globalPosition));
      if (!mounted || generation != colorPickGeneration) return;
      if (color == null) {
        message(context, 'Tap a visible colour, not a transparent area.');
        return;
      }
      final text = target.isEmpty ? null : p.layers.where((l) => l.id == target && l.type == LayerType.text).firstOrNull;
      if (target.isNotEmpty && text == null) {
        cancelColorPick();
        return;
      }
      change(() {
        if (text == null) {
          p.backgroundColor = color;
        } else {
          text.textColor = color;
        }
        colorPickTarget = null;
        colorPickGeneration++;
        colorSampling = false;
      });
    } catch (_) {
      if (mounted && generation == colorPickGeneration) message(context, 'Could not sample this colour. Try again.');
    } finally {
      if (mounted && generation == colorPickGeneration) setState(() => colorSampling = false);
    }
  }
  double? guideX, guideY;
  Offset dragTranslation = Offset.zero, dragCenter = Offset.zero;
  final dragStart = <String, (Offset, double, double)>{};
  double? handleStartDistance, handleStartScale;
  int? handlePointer;
  final zoom = TransformationController();
  final capture = GlobalKey();
  bool pan = false, preview = false, dirty = true, working = false;
  double fit = 1, startScale = 1, startAngle = 0;
  String? before;
  Offset? previousFocalPoint;
  bool firstDragUpdate = false;
  @override
  void dispose() {
    textController.dispose();
    textFocus.dispose();
    zoom.dispose();
    super.dispose();
  }

  void record(String state) {
    if (state == p.toJsonString()) return;
    undo.add(state);
    if (undo.length > 50) undo.removeAt(0);
    redo.clear();
    dirty = true;
  }

  void change(VoidCallback fn) {
    final s = p.toJsonString();
    setState(fn);
    record(s);
  }

  void clearSelection() {
    selected = null;
    chosen.clear();
    multiSelect = false;
  }

  void history(List<String> from, List<String> to) => setState(() {
    to.add(p.toJsonString());
    p = Project.fromJsonString(from.removeLast());
    clearSelection();
    dirty = true;
  });

  Set<String> idsFor(PosterLayer l) => l.groupId == null ? {l.id} : {
    for (final item in p.layers) if (item.groupId == l.groupId) item.id,
  };

  void choose(PosterLayer l) {
    if (textEditing) endText();
    setState(() {
      if (multiSelect) {
        final ids = idsFor(l);
        if (chosen.containsAll(ids)) {
          chosen.removeAll(ids);
        } else {
          chosen.addAll(ids);
        }
        selected = chosen.lastOrNull;
      } else {
        selected = l.id;
      }
    });
  }

  void toggleMultiSelect() {
    if (textEditing) endText();
    setState(() {
      if (multiSelect) {
        multiSelect = false;
        chosen.clear();
      } else {
        final ids = selectionIds;
        multiSelect = true;
        chosen..clear()..addAll(ids);
      }
    });
  }

  void groupSelection() {
    final members = activeLayers;
    if (members.length < 2 || members.any((l) => l.cutout == null)) return;
    change(() {
      final group = id();
      for (final l in members) { l.groupId = group; }
      multiSelect = false;
      chosen.clear();
      selected = members.last.id;
    });
  }

  void ungroupSelection() {
    final members = activeLayers;
    if (members.length < 2 || layer?.groupId == null) return;
    change(() {
      for (final l in members) { l.groupId = null; }
      clearSelection();
    });
  }

  void centerSelection() {
    final members = activeLayers;
    if (members.isEmpty) return;
    final delta = Offset(p.canvasWidth / 2, p.canvasHeight / 2) - selectionBounds(p, members).center;
    change(() { for (final l in members) { l.position += delta; } });
  }

  void duplicateSelection() {
    final members = activeLayers;
    if (members.isEmpty) return;
    change(() {
      final newGroup = members.length > 1 ? id() : null;
      final copies = [
        for (final (i, l) in members.indexed)
          l.copyWith(id: '${id()}-$i', position: l.position + const Offset(24,24))
            ..groupId = newGroup,
      ];
      p.layers.addAll(copies);
      clearSelection();
      selected = copies.last.id;
    });
  }

  void deleteSelection() {
    final ids = selectionIds.toSet();
    change(() { p.layers.removeWhere((l) => ids.contains(l.id)); clearSelection(); });
  }

  void beginText([PosterLayer? target]) {
    if (textEditing) endText();
    final snapshot = p.toJsonString();
    final newLayer = target ?? PosterLayer(
      id: id(), type: LayerType.text, text: '',
      position: Offset(p.canvasWidth / 2, p.canvasHeight / 2),
      fontSize: p.canvasWidth * .055,
      textColor: p.backgroundColor.a > 0 && p.backgroundColor.computeLuminance() < .3
          ? Colors.white : Colors.black,
    );
    setState(() {
      beforeTextEdit = snapshot;
      clearSelection();
      panel = 1;
      pan = false;
      selected = newLayer.id;
      if (target == null) p.layers.add(newLayer);
      editingTextId = newLayer.id;
      textController.value = TextEditingValue(
        text: newLayer.text, selection: TextSelection.collapsed(offset: newLayer.text.length),
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && textEditing) textFocus.requestFocus();
    });
  }

  void endText({bool cancel = false}) {
    if (!textEditing) return;
    final snapshot = beforeTextEdit!;
    final target = editingTextId;
    final value = textController.text;
    textFocus.unfocus();
    setState(() {
      editingTextId = null;
      beforeTextEdit = null;
      if (cancel || value.trim().isEmpty) {
        p = Project.fromJsonString(snapshot);
        selected = p.layers.any((l) => l.id == target) ? target : null;
      } else {
        p.layers.firstWhere((l) => l.id == target).text = value;
        record(snapshot);
      }
    });
  }

  void startDrag(PosterLayer l, ScaleStartDetails d) {
    if (textEditing) return;
    if (!selectionIds.contains(l.id)) choose(l);
    if (!selectionIds.contains(l.id)) return;
    startScale = l.scale;
    startAngle = l.rotation;
    final members = activeLayers;
    dragCenter = selectionBounds(p, members).center;
    dragStart
      ..clear()
      ..addEntries(members.map((l) => MapEntry(l.id, (l.position, l.scale, l.rotation))));
    dragTranslation = Offset.zero;
    previousFocalPoint = d.focalPoint;
    firstDragUpdate = true;
  }

  void drag(ScaleUpdateDetails d) {
    final previous = previousFocalPoint;
    final canvas = capture.currentContext?.findRenderObject() as RenderBox?;
    previousFocalPoint = d.focalPoint;
    if (previous == null || canvas == null || dragStart.isEmpty || textEditing) return;
    var delta = canvas.globalToLocal(d.focalPoint) - canvas.globalToLocal(previous);
    if (firstDragUpdate && delta == Offset.zero) {
      delta = rotateOffset(d.focalPointDelta * startScale, startAngle);
    }
    firstDragUpdate = false;
    before ??= p.toJsonString();
    dragTranslation += delta;
    // Clamp a common factor, preserving each member's proportions.
    final minFactor = dragStart.values.map((v) => .001 / v.$2).reduce(max);
    final maxFactor = dragStart.values.map((v) => 100 / v.$2).reduce(min);
    final factor = d.scale.clamp(minFactor, maxFactor);
    setState(() {
      final pivot = dragCenter + dragTranslation;
      final clamped = Offset(pivot.dx.clamp(0, p.canvasWidth.toDouble()), pivot.dy.clamp(0, p.canvasHeight.toDouble()));
      final members = activeLayers;
      for (final l in members) {
        final initial = dragStart[l.id];
        if (initial == null) continue;
        l.position = clamped + rotateOffset((initial.$1 - dragCenter) * factor, d.rotation);
        l.scale = initial.$2 * factor;
        l.rotation = initial.$3 + d.rotation;
      }
      guideX = guideY = null;
      if (snapEnabled && d.pointerCount == 1) {
        final ids = dragStart.keys.toSet();
        final result = alignmentSnap(selectionBounds(p, members),
          [for (final l in p.layers) if (!ids.contains(l.id)) selectionBounds(p, [l])],
          Size(p.canvasWidth.toDouble(), p.canvasHeight.toDouble()), 6 / max(fit, .001));
        for (final l in members) { l.position += result.delta; }
        guideX = result.x;
        guideY = result.y;
      }
    });
  }

  void finish() {
    previousFocalPoint = null;
    firstDragUpdate = false;
    dragStart.clear();
    setState(() {
      guideX = guideY = null;
      if (before != null) record(before!);
      before = null;
    });
  }

  // A corner grip is a dedicated direct-manipulation surface. Tracking its
  // pointer rather than a pan recognizer avoids touch-slop loss and competition
  // with the artboard's scale recognizer.
  void startHandle(PointerDownEvent d) {
    if (handlePointer != null) return;
    final l = layer;
    final canvas = capture.currentContext?.findRenderObject() as RenderBox?;
    if (l == null || canvas == null) return;
    handlePointer = d.pointer;
    before = p.toJsonString();
    handleStartDistance = (canvas.globalToLocal(d.position) - l.position).distance;
    handleStartScale = l.scale;
  }

  void resizeText(PointerMoveEvent d) {
    if (handlePointer != d.pointer) return;
    final l = layer;
    final canvas = capture.currentContext?.findRenderObject() as RenderBox?;
    if (l == null || canvas == null || handleStartDistance == null || handleStartDistance! < .001) return;
    final distance = (canvas.globalToLocal(d.position) - l.position).distance;
    setState(() => l.scale = (handleStartScale! * distance / handleStartDistance!).clamp(.001, 100));
  }

  void endHandle(PointerEvent d) {
    if (handlePointer != d.pointer) return;
    handlePointer = null;
    handleStartDistance = handleStartScale = null;
    finish();
  }

  Future<bool> save() async {
    if (textEditing) endText();
    final name = await prompt(context, 'Project name', p.name);
    if (name == null || !mounted) return false;
    try {
      p.name = name;
      await store.saveProject(p);
      dirty = false;
      if (mounted) message(context, 'Project saved');
      return true;
    } catch (e) {
      if (mounted) message(context, e);
      return false;
    }
  }

  Future<void> leave() async {
    if (pickingColor) { cancelColorPick(); return; }
    if (textEditing) { endText(); return; }
    final nav = Navigator.of(context);
    if (preview) {
      setState(() => preview = false);
      return;
    }
    if (dirty) {
      final action = await showDialog<int>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Save your changes?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, 0),
              child: const Text('Discard'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, 1),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (action == null || !mounted || action == 1 && !await save()) return;
    }
    if (nav.mounted) nav.pop();
  }

  Future<void> run(Future<void> Function() job) async {
    setState(() => working = true);
    try {
      await job();
    } catch (e) {
      if (mounted) message(context, e);
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Future<void> export(String type) async {
    if (textEditing) endText();
    late Uint8List bytes;
    if (type == 'Cutout PNG' || type == 'Overlay PNG') {
      bytes = await layer!.cutout!.cutoutImage.readAsBytes();
    } else {
      setState(() {
        preview = true;
        pan = false;
        zoom.value = Matrix4.identity();
      });
      for (final l in p.layers) {
        if (l.cutout != null && mounted) {
          Object? failure;
          await precacheImage(
            FileImage(l.cutout!.cutoutImage),
            context,
            onError: (e, _) => failure = e,
          );
          if (failure != null) {
            throw StateError('Could not load image: $failure');
          }
        }
      }
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          capture.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage();
      try {
        bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer
            .asUint8List();
      } finally {
        image.dispose();
      }
    }
    final name = await native.invokeMethod<String>('save', {
      'png': bytes,
      'jpg': type == 'JPG',
    });
    if (mounted) message(context, 'Saved $name to Pictures/Cutout Studio');
  }

  Widget action(String name, IconData icon, VoidCallback? fn) =>
      IconButton(tooltip: name, icon: Icon(icon), onPressed: fn);
  @override
  Widget build(BuildContext context) {
    final l = layer;
    final members = activeLayers;
    final group = members.length > 1;
    final scheme = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 960;
    final ratio = p.canvasWidth / p.canvasHeight;
    final label = ratio == .8
        ? '4:5 Portrait'
        : ratio == 1
        ? '1:1 Square'
        : ratio == 9 / 16
        ? '9:16 Story'
        : 'Custom';
    final editing = !preview && !pan && !pickingColor;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did && !working) leave();
      },
      child: AbsorbPointer(
        absorbing: working,
        child: Scaffold(
          appBar: AppBar(
            leading: action('Back', Icons.arrow_back, leave),
            leadingWidth: 40,
            title: pickingColor ? const Text('Pick colour') : wide
                ? Row(
                    children: [
                      const SizedBox(width: 205, child: StudioBrand()),
                      Expanded(
                        child: Text(
                          p.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      const LocalBadge(),
                    ],
                  )
                : width >= 405
                ? const StudioBrand()
                : width >= 360
                ? Icon(Icons.image_search_outlined, color: scheme.primary)
                : null,
            titleSpacing: 0,
            actions: [
              if (!pickingColor) ...[
              if (!preview && !textEditing) ...[
                action(
                  'Undo',
                  Icons.undo,
                  undo.isEmpty ? null : () => history(undo, redo),
                ),
                action(
                  'Redo',
                  Icons.redo,
                  redo.isEmpty ? null : () => history(redo, undo),
                ),
                action('Save', Icons.save_outlined, save),
              ],
              action(
                preview ? 'Edit' : 'Preview',
                preview ? Icons.edit : Icons.visibility_outlined,
                () { if (textEditing) endText(); setState(() => preview = !preview); },
              ),
              PopupMenuButton<String>(
                tooltip: 'Export',
                child: Container(
                  margin: const EdgeInsets.only(right: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.download, size: 17, color: scheme.onPrimary),
                      if (width >= 330)
                        Text(
                          ' Export',
                          style: TextStyle(
                            color: scheme.onPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                onSelected: (s) => run(() => export(s)),
                itemBuilder: (_) => [
                  for (final t in [
                    'PNG',
                    'JPG',
                    if (!group && l?.type == LayerType.product && l?.cutout != null)
                      'Cutout PNG',
                    if (!group && l?.type == LayerType.overlay && l?.cutout != null)
                      'Overlay PNG',
                  ])
                    PopupMenuItem(value: t, child: Text(t)),
                ],
              ),
              ],
            ],
          ),
          body: SafeArea(
            child: frame(
              Column(
                children: [
                  if (working) const LinearProgressIndicator(),
                  if (!preview && !textEditing && !pickingColor)
                    Row(
                      children: [
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              backgroundColor: scheme.surfaceContainerHigh,
                              foregroundColor: scheme.onSurface,
                            ),
                            onPressed: () => tool('Canvas'),
                            iconAlignment: IconAlignment.end,
                            icon: const Icon(Icons.expand_more, size: 16),
                            label: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const Spacer(flex: 1),
                        action(
                          'Layouts',
                          Icons.view_quilt_outlined,
                          () => tool('Layout'),
                        ),
                        action('Add text', Icons.title, () => beginText()),
                        action(
                          multiSelect ? 'Exit multiple selection' : 'Select multiple', Icons.select_all,
                          () => toggleMultiSelect(),
                        ),
                        action(
                          snapEnabled ? 'Disable alignment snapping' : 'Enable alignment snapping',
                          Icons.align_horizontal_center, () => setState(() => snapEnabled = !snapEnabled),
                        ),
                        action(
                          'Toggle grid',
                          dots ? Icons.grid_on : Icons.grid_off,
                          () => setState(() => dots = !dots),
                        ),
                      ],
                    ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: CustomPaint(
                        painter: dots && !preview ? const GridDots() : null,
                        child: LayoutBuilder(
                          builder: (c, b) {
                            fit =
                                min(
                                  b.maxWidth / p.canvasWidth,
                                  b.maxHeight / p.canvasHeight,
                                ) *
                                .89 *
                                zoom.value.getMaxScaleOnAxis();
                            final displayWidth =
                                min(b.maxWidth, b.maxHeight * ratio) * .89;
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                if (!preview &&
                                    displayWidth > 135 &&
                                    zoom.value.getMaxScaleOnAxis() == 1)
                                  Positioned(
                                    top: max(
                                      0,
                                      (b.maxHeight - displayWidth / ratio) / 2 -
                                          19,
                                    ),
                                    width: displayWidth,
                                    left: (b.maxWidth - displayWidth) / 2,
                                    child: DefaultTextStyle(
                                      style: micro.copyWith(
                                        fontSize: 9,
                                        letterSpacing: 1.1,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Flexible(
                                            child: FittedBox(
                                              child: Text('ARTBOARD 01'),
                                            ),
                                          ),
                                          Text(
                                            '${p.canvasWidth} × ${p.canvasHeight}',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                InteractiveViewer(
                                  key: viewer,
                                  transformationController: zoom,
                                  onInteractionUpdate: (_) => setState(() {}),
                                  panEnabled: pan,
                                  scaleEnabled: pan,
                                  minScale: 1,
                                  maxScale: 6,
                                  child: Center(
                                    child: FractionallySizedBox(
                                      widthFactor: .89,
                                      heightFactor: .89,
                                      child: FittedBox(
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black38,
                                                blurRadius: 45,
                                                offset: Offset(0, 18),
                                              ),
                                            ],
                                          ),
                                          width: p.canvasWidth.toDouble(),
                                          height: p.canvasHeight.toDouble(),
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              if (p.backgroundColor.a == 0)
                                                ColoredBox(
                                                  color: const Color(
                                                    0xfff4f4f4,
                                                  ),
                                                  child: CustomPaint(
                                                    painter: Paper(0),
                                                  ),
                                                ),
                                              PosterCapture(
                                                key: capture,
                                                child: IgnorePointer(
                                                  ignoring: !editing,
                                                  child: art(
                                                    p,
                                                    selected: editing
                                                        ? selected
                                                        : null,
                                                    selectionIds: editing ? selectionIds : const {},
                                                    selectionColor: scheme.primary,
                                                    select: choose,
                                                    editText: beginText,
                                                    editingTextId: editing ? editingTextId : null,
                                                    textController: textController,
                                                    textFocus: textFocus,
                                                    start: textEditing ? null : startDrag,
                                                    update: textEditing ? null : drag,
                                                    end: finish,
                                                  ),
                                                ),
                                              ),
                                              if (pickingColor)
                                                Positioned.fill(
                                                  child: GestureDetector(
                                                    key: const ValueKey('poster-eyedropper-target'),
                                                    behavior: HitTestBehavior.opaque,
                                                    onTapUp: colorSampling ? null : (d) => pickColorAt(d.globalPosition),
                                                    child: const SizedBox.expand(),
                                                  ),
                                                ),
                                              if (editing && !textEditing) ...[
                                                if (guideX != null)
                                                  Positioned(key: const ValueKey('alignment-guide-x'), left: guideX! - .75 / max(fit,.001), top: 0, bottom: 0,
                                                    child: IgnorePointer(child: ColoredBox(color: scheme.primary,
                                                      child: SizedBox(width: 1.5 / max(fit,.001))))),
                                                if (guideY != null)
                                                  Positioned(key: const ValueKey('alignment-guide-y'), top: guideY! - .75 / max(fit,.001), left: 0, right: 0,
                                                    child: IgnorePointer(child: ColoredBox(color: scheme.primary,
                                                      child: SizedBox(height: 1.5 / max(fit,.001))))),
                                                if (group)
                                                  Positioned.fromRect(rect: selectionBounds(p, members),
                                                    child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(
                                                      border: Border.all(color: scheme.primary, width: 1.5 / max(fit,.001)))))),
                                                if (!group && l?.type == LayerType.text)
                                                  for (final (i, point) in layerCorners(p, l!).indexed)
                                                    Positioned(
                                                      left: point.dx - 13 / max(fit,.001),
                                                      top: point.dy - 13 / max(fit,.001),
                                                      child: Listener(
                                                        key: ValueKey('text-resize-$i'),
                                                        behavior: HitTestBehavior.opaque,
                                                        onPointerDown: startHandle, onPointerMove: resizeText,
                                                        onPointerUp: endHandle, onPointerCancel: endHandle,
                                                        child: SizedBox(
                                                          width: 26 / max(fit,.001), height: 26 / max(fit,.001),
                                                          child: Center(child: Container(
                                                            width: 10 / max(fit,.001), height: 10 / max(fit,.001),
                                                            decoration: BoxDecoration(color: scheme.surface,
                                                              shape: BoxShape.circle,
                                                              border: Border.all(color: scheme.primary, width: 2 / max(fit,.001))),
                                                          )),
                                                        ),
                                                      ),
                                                    ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  if (pickingColor)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(children: [
                        Icon(Icons.colorize, color: scheme.primary),
                        const SizedBox(width: 8),
                        Expanded(child: Text(colorSampling ? 'Sampling colour…' : 'Tap a colour on the poster')),
                        TextButton(onPressed: cancelColorPick, child: const Text('Cancel')),
                      ]),
                    )
                  else if (textEditing)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: Row(children: [
                        TextButton(onPressed: () => endText(cancel: true), child: const Text('Cancel')),
                        const Spacer(),
                        FilledButton.icon(onPressed: endText, icon: const Icon(Icons.check), label: const Text('Done')),
                      ]),
                    )
                  else if (!preview) ...[
                    if (multiSelect)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(children: [
                          Expanded(child: Text('${members.length} selected', maxLines: 1)),
                          FilledButton.tonalIcon(
                            onPressed: members.length >= 2 && members.every((item) => item.cutout != null) ? groupSelection : null,
                            icon: const Icon(Icons.group_work_outlined), label: const Text('Group'),
                          ),
                          action('Exit multiple selection', Icons.close, toggleMultiSelect),
                        ]),
                      ),
                    if (l == null && !multiSelect || pan)
                      Row(
                        children: [
                          const SizedBox(width: 12),
                          Icon(Icons.circle, size: 7, color: scheme.primary),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'Ready to edit',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: scheme.primary, fontSize: 12),
                            ),
                          ),
                          action(
                            pan ? 'Move layers' : 'Zoom and pan',
                            pan ? Icons.touch_app : Icons.pan_tool_outlined,
                            () => setState(() => pan = !pan),
                          ),
                          action(
                            'Zoom out',
                            Icons.remove,
                            zoom.value.getMaxScaleOnAxis() <= 1
                                ? null
                                : () => zoomBy(-.25),
                          ),
                          Text(
                            '${(zoom.value.getMaxScaleOnAxis() * 100).round()}%',
                            style: const TextStyle(fontSize: 12),
                          ),
                          action(
                            'Zoom in',
                            Icons.add,
                            zoom.value.getMaxScaleOnAxis() >= 6
                                ? null
                                : () => zoomBy(.25),
                          ),
                          action(
                            'Fit canvas',
                            Icons.fit_screen_outlined,
                            () => zoomBy(-6),
                          ),
                        ],
                      ),
                    if (l != null && !pan && !multiSelect)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          action(
                            'Clear selection',
                            Icons.close,
                            () => setState(clearSelection),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 14),
                              child: Text(
                                group ? '${members.length} grouped' : l.cutout == null
                                    ? 'Text layer'
                                    : imageLayerLabel(p, l),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                          ),
                          if (group) action('Ungroup', Icons.group_work_outlined, ungroupSelection),
                          if (l.type == LayerType.text) action('Edit text', Icons.edit, () => beginText(l)),
                          action('Center', Icons.center_focus_strong, centerSelection),
                          action('Duplicate', Icons.copy, duplicateSelection),
                          action('Delete', Icons.delete_outline, deleteSelection),

                        ],
                      ),
                    if (!wide)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final e in {
                              'Templates': Icons.dashboard_outlined,
                              'Layout': Icons.grid_view,
                              'Photos': Icons.add_photo_alternate_outlined,
                              'Overlay': Icons.image_outlined,
                              'Text': Icons.title,
                              'Layers': Icons.layers_outlined,
                              'Background': Icons.palette_outlined,
                              if (l != null && !group) 'Transform': Icons.rotate_right,
                              if (!group && l?.type == LayerType.product &&
                                  l?.cutout != null)
                                'Refine': Icons.brush,
                              if (!group && l?.cutout != null) 'Adjust': Icons.tune,
                            }.entries)
                              TextButton(
                                onPressed: () => tool(e.key),
                                child: Column(
                                  children: [Icon(e.value), Text(e.key)],
                                ),
                              ),
                          ],
                        ),
                      ),
                  ] else
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('Preview • Tap download to export'),
                    ),
                ],
              ),
              wide,
            ),
          ),
        ),
      ),
    );
  }
}
