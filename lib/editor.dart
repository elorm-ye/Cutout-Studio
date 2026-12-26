part of 'main.dart';

void arrange(Project p, int mode) {
  p.layout = mode;
  final products = p.layers.where((l) => l.cutout != null).toList();
  if (products.isEmpty) return;
  final w = p.canvasWidth.toDouble(), h = p.canvasHeight.toDouble();
  final pad = min(w, h) * p.margin;
  final gap = min(w, h) * p.gap;
  final reserved = p.style >= 0;
  final area = Rect.fromLTRB(
    pad,
    pad + (reserved ? h * .15 : 0),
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
                      onScaleStart: (_) => select?.call(l),
                      onScaleUpdate: update,
                      onScaleEnd: (_) => end?.call(),
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          border: selected == l.id
                              ? Border.all(
                                  color: Colors.blue,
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
                                width: w * .88,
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
    before = p.toJsonString();
    startScale = l.scale;
    startAngle = l.rotation;
    setState(() => selected = l.id);
  }

  void drag(ScaleUpdateDetails d) {
    final l = layer;
    if (l == null) return;
    setState(() {
      final pos = l.position + d.focalPointDelta / fit;
      l.position = Offset(
        pos.dx.clamp(0, p.canvasWidth.toDouble()),
        pos.dy.clamp(0, p.canvasHeight.toDouble()),
      );
      l.scale = (startScale * d.scale).clamp(.001, 100);
      l.rotation = startAngle + d.rotation;
    });
  }

  void finish() {
    final l = layer;
    if (l == null) return;
    setState(() {
      final x = p.canvasWidth / 2, y = p.canvasHeight / 2;
      l.position = Offset(
        (l.position.dx - x).abs() * fit < 6 ? x : l.position.dx,
        (l.position.dy - y).abs() * fit < 6 ? y : l.position.dy,
      );
      record(before!);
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
    if (type == 'Cutout PNG') {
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
            throw StateError('Could not load product: $failure');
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
                icon: const Icon(Icons.download),
                onSelected: (s) => run(() => export(s)),
                itemBuilder: (_) => [
                  for (final t in [
                    'PNG',
                    'JPG',
                    if (l?.cutout != null) 'Cutout PNG',
                  ])
                    PopupMenuItem(value: t, child: Text(t)),
                ],
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (working) const LinearProgressIndicator(),
                Expanded(
                  child: ColoredBox(
                    color: const Color(0xffe5e5e5),
                    child: LayoutBuilder(
                      builder: (c, b) {
                        fit =
                            min(
                              b.maxWidth / p.canvasWidth,
                              b.maxHeight / p.canvasHeight,
                            ) *
                            .94 *
                            zoom.value.getMaxScaleOnAxis();
                        return InteractiveViewer(
                          transformationController: zoom,
                          onInteractionUpdate: (_) => setState(() {}),
                          panEnabled: pan,
                          scaleEnabled: pan,
                          minScale: 1,
                          maxScale: 6,
                          child: Center(
                            child: FractionallySizedBox(
                              widthFactor: .94,
                              heightFactor: .94,
                              child: FittedBox(
                                child: SizedBox(
                                  width: p.canvasWidth.toDouble(),
                                  height: p.canvasHeight.toDouble(),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      if (p.backgroundColor.a == 0)
                                        CustomPaint(painter: Paper(0)),
                                      RepaintBoundary(
                                        key: capture,
                                        child: IgnorePointer(
                                          ignoring: !editing,
                                          child: art(
                                            p,
                                            selected: editing ? selected : null,
                                            select: choose,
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
                                                              p.canvasWidth / 2)
                                                          .abs() *
                                                      fit <
                                                  6)
                                                const Center(
                                                  child: VerticalDivider(
                                                    color: Colors.blue,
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
                                                    color: Colors.blue,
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
                        );
                      },
                    ),
                  ),
                ),
                if (!preview) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      action(
                        pan ? 'Move layers' : 'Zoom and pan',
                        pan ? Icons.touch_app : Icons.pan_tool_outlined,
                        () => setState(() => pan = !pan),
                      ),
                      Flexible(
                        child: TextButton(
                          onPressed: () =>
                              setState(() => zoom.value = Matrix4.identity()),
                          child: FittedBox(
                            child: Text('${p.canvasWidth} × ${p.canvasHeight}'),
                          ),
                        ),
                      ),
                      if (l != null) ...[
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
                    ],
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final e in {
                          'Templates': Icons.dashboard_outlined,
                          'Layout': Icons.grid_view,
                          'Photos': Icons.add_photo_alternate_outlined,
                          'Text': Icons.title,
                          'Layers': Icons.layers_outlined,
                          'Background': Icons.palette_outlined,
                          'Canvas': Icons.aspect_ratio,
                          if (l != null) 'Transform': Icons.rotate_right,
                          if (l?.cutout != null) ...{
                            'Refine': Icons.brush,
                            'Adjust': Icons.tune,
                          },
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
          ),
        ),
      ),
    );
  }
}
