part of 'main.dart';

void arrange(Project p, int mode) {
  p.layout = mode;
  final products = p.layers
      .where((l) => l.type == LayerType.product && l.cutout != null)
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

Widget art(
  Project p, {
  bool thumbnail = false,
  String? selected,
  void Function(PosterLayer)? select,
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
                      onTap: () => select?.call(l),
                      onScaleStart: start == null ? null : (d) => start(l, d),
                      onScaleUpdate: update,
                      onScaleEnd: (_) => end?.call(),
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          border: selected == l.id
                              ? Border.all(
                                  color: const Color(0xff4da981),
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
                                width:
                                    w *
                                    (p.style == 7
                                        ? switch (l.id) {
                                            'caption0' ||
                                            'caption4' ||
                                            'caption5' => .48,
                                            'caption1' => .19,
                                            'caption6' => .26,
                                            _ => .88,
                                          }
                                        : .88),
                                child: Text(
                                  l.text,
                                  textScaler: TextScaler.noScaling,
                                  textAlign: l.textAlign,
                                  style: TextStyle(
                                    fontFamily: l.fontFamily,
                                    fontSize: l.fontSize,
                                    color: l.textColor,
                                    fontWeight: l.fontWeight,
                                    letterSpacing: l.letterSpacing,
                                    height: 1.15,
                                  ),
                                ),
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
  final undo = <String>[], redo = <String>[];
  final zoom = TransformationController();
  final capture = GlobalKey();
  bool pan = false, preview = false, dirty = true, working = false;
  double fit = 1, startScale = 1, startAngle = 0;
  String? before;
  Offset? previousFocalPoint;
  bool firstDragUpdate = false;
  @override
  void dispose() {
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

  void history(List<String> from, List<String> to) => setState(() {
    to.add(p.toJsonString());
    p = Project.fromJsonString(from.removeLast());
    selected = null;
    dirty = true;
  });
  void choose(PosterLayer l) {
    before = null;
    startScale = l.scale;
    startAngle = l.rotation;
    setState(() => selected = l.id);
  }

  void startDrag(PosterLayer l, ScaleStartDetails d) {
    choose(l);
    previousFocalPoint = d.focalPoint;
    firstDragUpdate = true;
  }

  void drag(ScaleUpdateDetails d) {
    final l = layer;
    final previous = previousFocalPoint;
    final canvas = capture.currentContext?.findRenderObject() as RenderBox?;
    previousFocalPoint = d.focalPoint;
    if (l == null || previous == null || canvas == null) return;
    // The gesture detector is inside the layer's rotation and scale.
    // Map both global points into the stable artboard coordinate system.
    var delta =
        canvas.globalToLocal(d.focalPoint) - canvas.globalToLocal(previous);
    if (firstDragUpdate && delta == Offset.zero) {
      // Flutter starts recognition after the touch slop is exceeded; the
      // start and first update can have the same global focal point. Keep
      // that first reported movement, undoing the layer's local transform.
      final local = d.focalPointDelta * startScale;
      delta = Offset(
        local.dx * cos(startAngle) - local.dy * sin(startAngle),
        local.dx * sin(startAngle) + local.dy * cos(startAngle),
      );
    }
    firstDragUpdate = false;
    before ??= p.toJsonString();
    setState(() {
      final pos = l.position + delta;
      l.position = Offset(
        pos.dx.clamp(0, p.canvasWidth.toDouble()),
        pos.dy.clamp(0, p.canvasHeight.toDouble()),
      );
      l.scale = (startScale * d.scale).clamp(.001, 100);
      l.rotation = startAngle + d.rotation;
    });
  }

  void finish() {
    previousFocalPoint = null;
    firstDragUpdate = false;
    final l = layer;
    if (l == null) return;
    setState(() {
      final x = p.canvasWidth / 2, y = p.canvasHeight / 2;
      l.position = Offset(
        (l.position.dx - x).abs() * fit < 6 ? x : l.position.dx,
        (l.position.dy - y).abs() * fit < 6 ? y : l.position.dy,
      );
      if (before != null) record(before!);
      before = null;
    });
  }

  Future<bool> save() async {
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
    final editing = !preview && !pan;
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
            title: wide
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
                ? const Icon(Icons.image_search_outlined, color: mint)
                : null,
            titleSpacing: 0,
            actions: [
              if (!preview) ...[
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
                () => setState(() => preview = !preview),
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
                    color: mint,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.download, size: 17, color: ink),
                      if (width >= 330)
                        const Text(
                          ' Export',
                          style: TextStyle(
                            color: ink,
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
                    if (l?.type == LayerType.product && l?.cutout != null)
                      'Cutout PNG',
                    if (l?.type == LayerType.overlay && l?.cutout != null)
                      'Overlay PNG',
                  ])
                    PopupMenuItem(value: t, child: Text(t)),
                ],
              ),
            ],
          ),
          body: SafeArea(
            child: frame(
              Column(
                children: [
                  if (working) const LinearProgressIndicator(),
                  if (!preview)
                    Row(
                      children: [
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              backgroundColor: field,
                              foregroundColor: Colors.white,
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
                        action('Add text', Icons.title, () => tool('Text')),
                        action(
                          'Toggle grid',
                          dots ? Icons.grid_on : Icons.grid_off,
                          () => setState(() => dots = !dots),
                        ),
                      ],
                    ),
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: field,
                        border: Border.symmetric(
                          horizontal: BorderSide(color: line),
                        ),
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
                                              RepaintBoundary(
                                                key: capture,
                                                child: IgnorePointer(
                                                  ignoring: !editing,
                                                  child: art(
                                                    p,
                                                    selected: editing
                                                        ? selected
                                                        : null,
                                                    select: choose,
                                                    start: startDrag,
                                                    update: drag,
                                                    end: finish,
                                                  ),
                                                ),
                                              ),
                                              if (editing &&
                                                  l != null &&
                                                  before != null)
                                                IgnorePointer(
                                                  child: Stack(
                                                    children: [
                                                      if ((l.position.dx -
                                                                      p.canvasWidth /
                                                                          2)
                                                                  .abs() *
                                                              fit <
                                                          6)
                                                        const Center(
                                                          child:
                                                              VerticalDivider(
                                                                color: mint,
                                                              ),
                                                        ),
                                                      if ((l.position.dy -
                                                                      p.canvasHeight /
                                                                          2)
                                                                  .abs() *
                                                              fit <
                                                          6)
                                                        const Center(
                                                          child: Divider(
                                                            color: mint,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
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
                  if (!preview) ...[
                    if (l == null || pan)
                      Row(
                        children: [
                          const SizedBox(width: 12),
                          const Icon(Icons.circle, size: 7, color: mint),
                          const SizedBox(width: 7),
                          const Expanded(
                            child: Text(
                              'Ready to edit',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: mint, fontSize: 12),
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
                    if (l != null && !pan)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          action(
                            'Clear selection',
                            Icons.close,
                            () => setState(() => selected = null),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 14),
                              child: Text(
                                l.cutout == null
                                    ? 'Text layer'
                                    : imageLayerLabel(p, l),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: mint,
                                ),
                              ),
                            ),
                          ),
                          action(
                            'Center',
                            Icons.center_focus_strong,
                            () => change(
                              () => l.position = Offset(
                                p.canvasWidth / 2,
                                p.canvasHeight / 2,
                              ),
                            ),
                          ),
                          action(
                            'Duplicate',
                            Icons.copy,
                            () => change(() {
                              final copy = l.copyWith(
                                id: id(),
                                position: l.position + const Offset(24, 24),
                              );
                              p.layers.add(copy);
                              selected = copy.id;
                            }),
                          ),
                          action(
                            'Delete',
                            Icons.delete_outline,
                            () => change(() {
                              p.layers.remove(l);
                              selected = null;
                            }),
                          ),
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
                              if (l != null) 'Transform': Icons.rotate_right,
                              if (l?.type == LayerType.product &&
                                  l?.cutout != null)
                                'Refine': Icons.brush,
                              if (l?.cutout != null) 'Adjust': Icons.tune,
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
