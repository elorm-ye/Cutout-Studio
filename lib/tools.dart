part of 'main.dart';

class Refine extends StatefulWidget {
  final ProductCutout product;
  const Refine(this.product, {super.key});
  @override
  State<Refine> createState() => _Refine();
}

class _Refine extends State<Refine> {
  double radius = .04;
  late double threshold = widget.product.maskThreshold;
  bool restore = false, busy = false;
  late final strokes = widget.product.maskStrokes
      .map((stroke) => List<double>.of(stroke))
      .toList();
  late int rendered = strokes.length;
  late ProductCutout current = widget.product;
  Future<void> apply() async {
    setState(() => busy = true);
    try {
      final result = await cut(current.originalImage.path, threshold, strokes);
      if (mounted) {
        setState(() {
          current = current.copyWith(
            originalImage: result.originalImage,
            cutoutImage: result.cutoutImage,
            originalSize: result.originalSize,
            cutoutSize: result.cutoutSize,
            productBounds: result.productBounds,
            maskConfidence: result.maskConfidence,
            maskThreshold: result.maskThreshold,
            maskStrokes: result.maskStrokes,
          );
          rendered = strokes.length;
        });
      }
    } catch (e) {
      if (mounted) message(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = current.originalSize;
    final rect = current.productBounds;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Refine mask'),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context, current),
            child: const Text('Apply'),
          ),
        ],
      ),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: busy,
          child: Column(
            children: [
              const Text('Brush over the original to restore or erase.'),
              const Text('Previous brush edits are kept when refining again.'),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: size.aspectRatio,
                    child: LayoutBuilder(
                      builder: (c, b) {
                        final ratio = b.maxWidth / size.width;
                        void mark(Offset point) => setState(
                          () => strokes.add([
                            point.dx / ratio,
                            point.dy / ratio,
                            size.shortestSide * radius,
                            restore ? 1.0 : 0.0,
                          ]),
                        );
                        return GestureDetector(
                          onPanStart: (d) => mark(d.localPosition),
                          onPanUpdate: (d) => mark(d.localPosition),
                          onPanEnd: (_) => apply(),
                          onTapUp: (d) {
                            mark(d.localPosition);
                            apply();
                          },
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CustomPaint(painter: Paper(0)),
                              Opacity(
                                opacity: .22,
                                child: Image.file(
                                  current.originalImage,
                                  cacheWidth: 800,
                                  fit: BoxFit.fill,
                                ),
                              ),
                              Positioned.fromRect(
                                rect: Rect.fromLTWH(
                                  rect.left * ratio,
                                  rect.top * ratio,
                                  rect.width * ratio,
                                  rect.height * ratio,
                                ),
                                child: Image.file(
                                  current.cutoutImage,
                                  fit: BoxFit.fill,
                                ),
                              ),
                              if (!busy)
                                CustomPaint(
                                  painter: Brush(
                                    strokes.skip(rendered).toList(),
                                    ratio,
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              if (busy) const LinearProgressIndicator(),
              Wrap(
                children: [
                  for (final r in [false, true])
                    ChoiceChip(
                      label: Text(r ? 'Restore' : 'Erase'),
                      selected: r == restore,
                      onSelected: (_) => setState(() => restore = r),
                    ),
                  TextButton(
                    onPressed: () {
                      strokes.clear();
                      rendered = 0;
                      threshold = .5;
                      apply();
                    },
                    child: const Text('Reset'),
                  ),
                ],
              ),
              const Text('Brush radius'),
              Slider(
                value: radius,
                min: .005,
                max: .15,
                onChanged: (v) => setState(() => radius = v),
              ),
              const Text('Foreground threshold'),
              Slider(
                value: threshold,
                min: .25,
                max: .75,
                onChanged: (v) => setState(() => threshold = v),
                onChangeEnd: (_) => apply(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Brush extends CustomPainter {
  final List<List<double>> points;
  final double ratio;
  Brush(this.points, this.ratio);
  @override
  void paint(Canvas canvas, Size size) {
    for (final point in points) {
      canvas.drawCircle(
        Offset(point[0], point[1]) * ratio,
        point[2] * ratio,
        Paint()
          ..color = point[3] == 0
              ? const Color(0x22ff0000)
              : const Color(0x2200ff00),
      );
    }
  }

  @override
  bool shouldRepaint(Brush old) => true;
}

Future<String?> prompt(BuildContext context, String title, String value) {
  var text = value;
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: value,
        autofocus: true,
        maxLines: 3,
        onChanged: (v) => text = v,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (text.trim().isNotEmpty) Navigator.pop(c, text.trim());
          },
          child: const Text('Apply'),
        ),
      ],
    ),
  );
}

void applyTemplate(Project p, int i) {
  final t = kTemplates[i];
  final dark = t.backgroundColor.computeLuminance() < .3;
  p.style = i;
  p.backgroundColor = t.backgroundColor;
  p.texture = [0, 3, 0, 1, 2, 3, 1, 0][i];
  p.layers.removeWhere((l) => l.id.startsWith('caption'));
  p.margin = [.07, .09, .055, .08, .04, .1, .055, .04][i];
  if (i == 7) {
    final w = p.canvasWidth.toDouble(), h = p.canvasHeight.toDouble();
    const specs = [
      (.31, .075, .023, .003),
      (.835, .075, .023, .003),
      (.5, .17, .151, -.002),
      (.5, .275, .021, .009),
      (.31, .915, .025, .001),
      (.31, .947, .016, .002),
      (.8, .924, .061, 0.0),
    ];
    for (final (j, s) in specs.indexed) {
      p.layers.add(
        PosterLayer(
          id: 'caption$j',
          type: LayerType.text,
          text: t.sampleTexts[j],
          position: Offset(w * s.$1, h * s.$2),
          fontFamily: j == 2 || j == 6 ? 'Anton' : 'Inter',
          textAlign: [0, 4, 5].contains(j)
              ? TextAlign.left
              : j == 1 || j == 6
              ? TextAlign.right
              : TextAlign.center,
          fontSize: min(w, h * .85) * s.$3,
          letterSpacing: w * s.$4,
          textColor: const Color(0xff26241f),
        ),
      );
    }
    arrange(p, 0);
    return;
  }
  for (int j = 0; j < t.sampleTexts.length; j++) {
    final size =
        p.canvasWidth *
        (j == 0 ? [.069, .064, .082, .045, .062, .056, .073, .089][i] : .032);
    p.layers.add(
      PosterLayer(
        id: 'caption$j',
        type: LayerType.text,
        text: t.sampleTexts[j],
        fontSize: size,
        position: Offset(
          p.canvasWidth / 2,
          p.canvasHeight * (j == 0 ? .105 : .91),
        ),
        fontFamily: j == 0 && [0, 1, 3, 5].contains(i) ? 'Playfair' : 'Inter',
        fontWeight: [2, 6, 7].contains(i) ? FontWeight.bold : FontWeight.normal,
        letterSpacing:
            p.canvasWidth *
            (j == 1
                ? .006
                : i == 7
                ? -.003
                : .001),
        textAlign: [4, 6, 7].contains(i) ? TextAlign.left : TextAlign.center,
        textColor: dark
            ? (i == 5 ? const Color(0xffe5cea3) : Colors.white)
            : const Color(0xff191815),
      ),
    );
  }
  arrange(p, [0, 1, 0, 1, 2, 0, 2, 1][i]);
}

/// Six-digit HEX values and HSV controls share one local colour state.
/// Only a committed selection changes the poster, so Cancel is non-destructive.
String posterColorHex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

Color? parsePosterColor(String value) {
  final hex = value.trim().replaceFirst(RegExp(r'^#'), '');
  if (!RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(hex)) return null;
  return Color(0xFF000000 | int.parse(hex, radix: 16));
}

class PosterColorDialog extends StatefulWidget {
  final Color initial;
  const PosterColorDialog(this.initial, {super.key});

  @override
  State<PosterColorDialog> createState() => _PosterColorDialogState();
}

class _PosterColorDialogState extends State<PosterColorDialog> {
  late HSVColor hsv = HSVColor.fromColor(widget.initial.withValues(alpha: 1));
  late final TextEditingController hex =
      TextEditingController(text: posterColorHex(hsv.toColor()));
  bool valid = true;

  @override
  void dispose() {
    hex.dispose();
    super.dispose();
  }

  void update(HSVColor color) {
    setState(() {
      hsv = color;
      hex.text = posterColorHex(color.toColor());
      valid = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Custom colour'),
      scrollable: true,
      content: SizedBox(
        width: 330,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 64,
              decoration: BoxDecoration(
                color: hsv.toColor(),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.outlineVariant),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Hue'),
            Slider(
              key: const ValueKey('colour-hue'),
              value: hsv.hue,
              min: 0, max: 360,
              activeColor: HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor(),
              onChanged: (v) => update(hsv.withHue(v)),
            ),
            const Text('Saturation'),
            Slider(
              key: const ValueKey('colour-saturation'),
              value: hsv.saturation,
              onChanged: (v) => update(hsv.withSaturation(v)),
            ),
            const Text('Brightness'),
            Slider(
              key: const ValueKey('colour-brightness'),
              value: hsv.value,
              onChanged: (v) => update(hsv.withValue(v)),
            ),
            TextField(
              key: const ValueKey('colour-hex'),
              controller: hex,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              keyboardType: TextInputType.visiblePassword,
              decoration: InputDecoration(
                labelText: 'HEX',
                hintText: '#1A73E8',
                errorText: valid ? null : 'Enter six hexadecimal digits',
              ),
              onChanged: (value) {
                final color = parsePosterColor(value);
                setState(() {
                  valid = color != null;
                  if (color != null) hsv = HSVColor.fromColor(color);
                });
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: valid ? () => Navigator.pop(context, hsv.toColor()) : null,
          child: const Text('Apply colour'),
        ),
      ],
    );
  }
}

extension _Tools on _Editor {
  void adjust(PosterLayer l, List<double> values) {
    if (values.every((x) => x == 0)) return;
    run(() async {
      final path = await native.invokeMethod<String>('adjust', {
        'path': l.cutout!.cutoutImage.path,
        'values': values,
      });
      if (mounted) {
        change(() => l.cutout = l.cutout!.copyWith(cutoutImage: File(path!)));
      }
    });
  }

  void template(int i) {
    applyTemplate(p, i);
    clearSelection();
    panel = 1;
  }

  Future<void> tool(String name) async {
    if (textEditing) endText();
    final l = layer;
    final grouped = activeLayers.length > 1;
    if (name == 'Text' && l?.type != LayerType.text) {
      beginText();
      return;
    }
    if (grouped && ['Transform', 'Refine', 'Adjust'].contains(name)) return;
    if (name == 'Photos' || name == 'Overlay') {
      if (working) return;
      await run(() async {
        final overlay = name == 'Overlay';
        final items = await pick(context, asOverlay: overlay);
        if (items.isNotEmpty && mounted) {
          change(() {
            if (overlay) {
              addOverlayLayers(p, items);
              clearSelection();
              selected = items.last.id;
              panel = 1;
            } else {
              p.layers.insertAll(0, items);
              arrange(p, p.layout);
            }
          });
        }
      });
      return;
    }
    if (name == 'Refine') {
      if (l?.type != LayerType.product || l?.cutout == null) return;
      final result = await Navigator.push<ProductCutout>(
        context,
        MaterialPageRoute(builder: (_) => Refine(l!.cutout!)),
      );
      if (result != null && mounted) change(() => l!.cutout = result);
      return;
    }
    final snapshot = p.toJsonString();
    String? sampleTarget;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: name == 'Background' || name == 'Text',
      constraints: (name == 'Background' || name == 'Text')
          ? BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .75) : null,
      builder: (c) => StatefulBuilder(
        builder: (c, refresh) {
          void edit(VoidCallback fn) {
            rebuild(fn);
            refresh(() {});
          }

          void close() => Navigator.pop(c);
          Widget slider(
            String title,
            double v,
            double min,
            double max,
            ValueChanged<double> fn,
          ) => Row(
            children: [
              SizedBox(width: 114, child: Text(title)),
              Expanded(
                child: Slider(
                  value: v.clamp(min, max),
                  min: min,
                  max: max,
                  onChanged: (x) => edit(() => fn(x)),
                ),
              ),
              Text(v.toStringAsFixed(2)),
            ],
          );
          Widget colors(Color value, ValueChanged<Color> fn) {
            final scheme = Theme.of(c).colorScheme;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.palette_outlined),
                    label: const Text('Custom colour'),
                    onPressed: () async {
                      final color = await showDialog<Color>(
                        context: c, builder: (_) => PosterColorDialog(value),
                      );
                      if (color != null && mounted && c.mounted) edit(() => fn(color));
                    },
                  ),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.colorize),
                    label: const Text('Eyedropper'),
                    onPressed: () {
                      sampleTarget = name == 'Background' ? '' : l?.id;
                      close();
                    },
                  ),
                ]),
                const SizedBox(height: 12),
                Text(value.a == 0 ? 'Transparent' : 'Selected: ${posterColorHex(value)}',
                    style: TextStyle(color: scheme.onSurfaceVariant)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4, runSpacing: 4,
                  children: [
                    if (name == 'Background')
                      IconButton(
                        tooltip: 'Transparent',
                        style: IconButton.styleFrom(side: BorderSide(color: scheme.outline)),
                        onPressed: () => edit(() => fn(Colors.transparent)),
                        icon: Icon(Icons.grid_on, color: value.a == 0 ? scheme.primary : scheme.onSurfaceVariant),
                      ),
                    for (final swatch in kPaletteColors)
                      IconButton(
                        tooltip: swatch.name,
                        style: IconButton.styleFrom(
                          backgroundColor: swatch.color,
                          side: BorderSide(color: scheme.outlineVariant),
                          minimumSize: const Size(42,42),
                        ),
                        onPressed: () => edit(() => fn(swatch.color)),
                        icon: Icon(Icons.check,
                          color: swatch.color.toARGB32() == value.toARGB32()
                              ? (swatch.color.computeLuminance() > .45 ? Colors.black : Colors.white)
                              : Colors.transparent),
                      ),
                  ],
                ),
              ],
            );
          }
          final text = l?.type == LayerType.text ? l : null;
          void write([PosterLayer? target]) {
            close();
            // Wait until the sheet route is dismissed before requesting the
            // real canvas text field's keyboard focus.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) beginText(target);
            });
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(onPressed: close, child: const Text('Done')),
                  ],
                ),
                if (name == 'Templates')
                  for (int i = 0; i < kTemplates.length; i++)
                    ListTile(
                      leading: Container(
                        width: 45,
                        height: 52,
                        color: kTemplates[i].backgroundColor,
                        alignment: Alignment.center,
                        child: Text(
                          'Aa',
                          style: TextStyle(
                            fontFamily: [0, 1, 3, 5].contains(i)
                                ? 'Playfair'
                                : 'Inter',
                            color: [5, 7].contains(i)
                                ? Colors.white
                                : Colors.black,
                          ),
                        ),
                      ),
                      title: Text(kTemplates[i].name),
                      subtitle: Text(kTemplates[i].description),
                      onTap: () {
                        edit(() => template(i));
                        close();
                      },
                    ),
                if (name == 'Layers')
                  for (final item in p.layers.reversed)
                    ListTile(
                      selected: selectionIds.contains(item.id),
                      leading: item.cutout == null
                          ? const Icon(Icons.title)
                          : Image.file(
                              item.cutout!.cutoutImage,
                              width: 44,
                              cacheWidth: 100,
                            ),
                      title: Text(
                        item.cutout == null
                            ? item.text
                            : imageLayerLabel(p, item),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        choose(item);
                        if (multiSelect) { refresh(() {}); } else { close(); }
                      },
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final d in [1, -1])
                            action(
                              d == 1 ? 'Forward' : 'Backward',
                              d == 1
                                  ? Icons.arrow_upward
                                  : Icons.arrow_downward,
                              () {
                                final ids = idsFor(item);
                                final moving = p.layers.where((l) => ids.contains(l.id)).toList();
                                final positions = moving.map(p.layers.indexOf);
                                final edge = d == 1 ? positions.reduce(max) : positions.reduce(min);
                                if (edge + d >= 0 && edge + d < p.layers.length) {
                                  final neighbor = p.layers[edge + d];
                                  final neighborIds = idsFor(neighbor);
                                  edit(() {
                                    p.layers.removeWhere((l) => ids.contains(l.id));
                                    final neighbors = p.layers.where((l) => neighborIds.contains(l.id)).map(p.layers.indexOf);
                                    final index = d == 1 ? neighbors.reduce(max)+1 : neighbors.reduce(min);
                                    p.layers.insertAll(index, moving);
                                  });
                                }
                              },
                            ),
                        ],
                      ),
                    ),
                if (name == 'Layout') ...[
                  Wrap(
                    children: [
                      for (int i = 0; i < 3; i++)
                        ChoiceChip(
                          label: Text(['Balanced', 'Tall', 'Wide'][i]),
                          selected: p.layout == i,
                          onSelected: (_) => edit(() => arrange(p, i)),
                        ),
                    ],
                  ),
                  slider('Margins', p.margin, 0, .16, (v) {
                    p.margin = v;
                    arrange(p, p.layout);
                  }),
                  slider('Spacing', p.gap, 0, .14, (v) {
                    p.gap = v;
                    arrange(p, p.layout);
                  }),
                ],
                if (name == 'Background') ...[
                  Wrap(
                    children: [
                      for (int i = 0; i < 4; i++)
                        ChoiceChip(
                          label: Text(['Solid', 'Paper', 'Grid', 'Frame'][i]),
                          selected: p.texture == i,
                          onSelected: (_) => edit(() => p.texture = i),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  colors(p.backgroundColor, (v) => p.backgroundColor = v),
                ],
                if (name == 'Transform' && l != null) ...[
                  slider(
                    'Scale',
                    l.scale,
                    .005,
                    max(4, l.scale * 1.2),
                    (v) => l.scale = v,
                  ),
                  slider(
                    'Rotation',
                    l.rotation,
                    -pi,
                    pi,
                    (v) => l.rotation = v,
                  ),
                ],
                if (name == 'Text') ...[
                  FilledButton(
                    onPressed: () => write(),
                    child: const Text('Add text'),
                  ),
                  if (text != null) ...[
                    ListTile(
                      title: Text(text.text),
                      subtitle: const Text('Edit directly on canvas'),
                      trailing: const Icon(Icons.edit),
                      onTap: () => write(text),
                    ),
                    Wrap(
                      children: [
                        for (final font in ['Inter', 'Playfair', 'Anton'])
                          ChoiceChip(
                            label: Text(
                              font,
                              style: TextStyle(fontFamily: font),
                            ),
                            selected: text.fontFamily == font,
                            onSelected: (_) =>
                                edit(() => text.fontFamily = font),
                          ),
                        action(
                          'Bold',
                          Icons.format_bold,
                          () => edit(
                            () => text.fontWeight =
                                text.fontWeight == FontWeight.bold
                                ? FontWeight.normal
                                : FontWeight.bold,
                          ),
                        ),
                        for (final a in [
                          TextAlign.left,
                          TextAlign.center,
                          TextAlign.right,
                        ])
                          action(
                            a.name,
                            [
                              Icons.format_align_left,
                              Icons.format_align_right,
                              Icons.format_align_center,
                            ][a.index],
                            () => edit(() => text.textAlign = a),
                          ),
                      ],
                    ),
                    slider(
                      'Font size',
                      text.fontSize,
                      6,
                      p.canvasWidth * .3,
                      (v) => text.fontSize = v,
                    ),
                    slider(
                      'Tracking',
                      text.letterSpacing,
                      -5,
                      30,
                      (v) => text.letterSpacing = v,
                    ),
                    colors(text.textColor, (v) => text.textColor = v),
                  ] else
                    const Text('Select a text layer to change its lettering.'),
                ],
                if (name == 'Canvas')
                  for (final size in kCanvasPresets)
                    ListTile(
                      title: Text(size.name),
                      subtitle: Text('${size.width} × ${size.height}'),
                      onTap: () async {
                        int w = size.width, h = size.height;
                        if (size.name == 'Custom') {
                          final s = await prompt(
                            c,
                            'Width × height (256–4096)',
                            '${p.canvasWidth} x ${p.canvasHeight}',
                          );
                          if (!mounted || !c.mounted || s == null) return;
                          final match = RegExp(
                            r'^(\d{3,4})\s*[xX×]\s*(\d{3,4})$',
                          ).firstMatch(s);
                          if (match == null ||
                              min(
                                    w = int.parse(match[1]!),
                                    h = int.parse(match[2]!),
                                  ) <
                                  256 ||
                              max(w, h) > 4096 ||
                              w * h > 12000000) {
                            close();
                            message(
                              context,
                              'Use 256–4096 px, up to 12 megapixels',
                            );
                            return;
                          }
                        }
                        edit(() {
                          final sx = w / p.canvasWidth, sy = h / p.canvasHeight;
                          final uniform = min(sx, sy);
                          final centers = {
                            for (final groupId in p.layers.map((l) => l.groupId).whereType<String>().toSet())
                              groupId: selectionBounds(p, p.layers.where((l) => l.groupId == groupId)).center,
                          };
                          for (final item in p.layers) {
                            final center = centers[item.groupId];
                            if (center != null) {
                              // Resize a group as a single object, preserving
                              // the member-to-member geometry across aspect ratios.
                              item.position = center.scale(sx, sy) + (item.position - center) * uniform;
                              item.scale *= uniform;
                            } else {
                              item.position = item.position.scale(sx, sy);
                              if (item.type == LayerType.overlay) item.scale *= uniform;
                            }
                            item.fontSize *= sx;
                            item.letterSpacing *= sx;
                          }
                          p.canvasWidth = w;
                          p.canvasHeight = h;
                          arrange(p, p.layout);
                        });
                        close();
                      },
                    ),
                if (name == 'Adjust')
                  Adjustments(
                    apply: (v) {
                      close();
                      adjust(l!, v);
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
    if (mounted) {
      rebuild(() => record(snapshot));
      if (sampleTarget != null) startColorPick(sampleTarget!);
    }
  }
}
