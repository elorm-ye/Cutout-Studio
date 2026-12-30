part of 'main.dart';

const mint = Color(0xff9cebc4),
    ink = Color(0xff15271e),
    panelColor = Color(0xff202422),
    field = Color(0xff2a2e2c),
    line = Color(0xff393f3c),
    muted = Color(0xffb3bdb8);
const micro = TextStyle(
  fontFamily: 'Inter',
  fontSize: 11,
  letterSpacing: 1.45,
  fontWeight: FontWeight.w600,
  color: muted,
);
const order = [7, 0, 1, 2, 3, 4, 5, 6];

class StudioBrand extends StatelessWidget {
  const StudioBrand({super.key});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: mint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.image_search_outlined, color: ink, size: 21),
      ),
      const SizedBox(width: 10),
      Flexible(
        child: FittedBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cutout Studio',
                style: TextStyle(
                  fontSize: 17,
                  letterSpacing: -.55,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'PRODUCT POSTER MAKER',
                style: TextStyle(
                  fontSize: 8, letterSpacing: 1.2,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class LocalBadge extends StatelessWidget {
  const LocalBadge({super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(99),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.offline_pin_rounded,
              size: 14, color: scheme.onSecondaryContainer),
          const SizedBox(width: 5),
          Text(
            'Local editing',
            style: TextStyle(fontSize: 11, color: scheme.onSecondaryContainer),
          ),
        ],
      ),
    );
  }
}

class GridDots extends CustomPainter {
  final Color color;
  const GridDots([this.color = const Color(0xff454c48)]);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (double x = 10; x < size.width; x += 19) {
      for (double y = 10; y < size.height; y += 19) {
        canvas.drawCircle(Offset(x, y), .8, paint);
      }
    }
  }

  @override
  bool shouldRepaint(GridDots old) => old.color != color;
}

class ImportCard extends StatelessWidget {
  final VoidCallback onImport;
  final bool home;
  const ImportCard({required this.onImport, this.home = false, super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: home ? scheme.primaryContainer : scheme.surfaceContainerHigh,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(home ? 32 : 24),
      child: CustomPaint(
        painter: home
            ? GridDots(scheme.onPrimaryContainer.withValues(alpha: .11))
            : null,
        child: Padding(
          padding: EdgeInsets.all(home ? 22 : 14),
          child: Column(
            children: [
              Container(
                width: home ? 66 : 46,
                height: home ? 66 : 46,
                decoration: BoxDecoration(
                  color: home ? scheme.primary : scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(home ? 23 : 16),
                ),
                child: Icon(Icons.auto_awesome_mosaic_rounded,
                  color: home
                      ? scheme.onPrimary
                      : scheme.onSecondaryContainer,
                  size: home ? 32 : 25,
                ),
              ),
              if (home) ...[
                const SizedBox(height: 14),
                Text(
                  'Import product photos',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: scheme.onPrimaryContainer,
                    letterSpacing: -.9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Remove backgrounds on your device and arrange your products on a poster.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onPrimaryContainer,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onImport,
                icon: const Icon(Icons.add_photo_alternate_rounded),
                label: Text(home ? 'Create New Poster' : 'Import photos'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TemplateTile extends StatelessWidget {
  final int i;
  final VoidCallback onTap;
  final Project? project;
  const TemplateTile(this.i, {required this.onTap, this.project, super.key});
  @override
  Widget build(BuildContext context) {
    final t = kTemplates[i], chosen = project?.style == i;
    final scheme = Theme.of(context).colorScheme;
    final image = project?.layers
        .where((l) => l.type == LayerType.product && l.cutout != null)
        .firstOrNull
        ?.cutout;
    final color = i == 5 ? Colors.white : const Color(0xff211f1a);
    return Material(
      color: chosen ? scheme.secondaryContainer : scheme.surfaceContainerHigh,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: chosen ? scheme.primary : scheme.outlineVariant,
          width: chosen ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ColoredBox(
                color: t.backgroundColor,
                child: Padding(
                  padding: const EdgeInsets.all(7),
                  child: Column(
                    children: [
                      FittedBox(
                        child: Text(
                          i == 7 ? 'AFTER HOURS' : t.sampleTexts.first,
                          style: TextStyle(
                            fontFamily: [0, 1, 3, 5].contains(i)
                                ? 'Playfair'
                                : 'Anton',
                            fontSize: 21,
                            color: color,
                          ),
                        ),
                      ),
                      Expanded(
                        child: image == null
                            ? CustomPaint(
                                painter: _Garment(color),
                                size: Size.infinite,
                              )
                            : Image.file(image.cutoutImage, cacheWidth: 180),
                      ),
                      FittedBox(
                        child: Text(
                          t.sampleTexts.last,
                          style: TextStyle(
                            fontSize: 8,
                            color: color,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                t.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: chosen ? scheme.onSecondaryContainer : scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// A neutral garment illustration for empty template thumbnails only.
class _Garment extends CustomPainter {
  final Color color;
  _Garment(this.color);
  @override
  void paint(Canvas c, Size size) {
    final s = min(size.width / 100, size.height / 82);
    c.translate((size.width - 100 * s) / 2, (size.height - 82 * s) / 2);
    c.scale(s);
    final path = Path()
      ..moveTo(35, 4)
      ..quadraticBezierTo(50, 17, 65, 4)
      ..lineTo(81, 10)
      ..lineTo(99, 30)
      ..lineTo(84, 43)
      ..lineTo(76, 35)
      ..lineTo(77, 78)
      ..lineTo(23, 78)
      ..lineTo(24, 35)
      ..lineTo(16, 43)
      ..lineTo(1, 30)
      ..lineTo(19, 10)
      ..close();
    c.drawPath(path, Paint()..color = color);
    final detail = Paint()
      ..color = const Color(0xff968d7f)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    c.drawPath(
      Path()
        ..moveTo(34, 6)
        ..quadraticBezierTo(50, 24, 66, 6)
        ..moveTo(25, 74)
        ..lineTo(75, 74),
      detail,
    );
    c.drawCircle(const Offset(50, 40), 13, detail);
    for (int i = 0; i < 12; i++) {
      c.drawLine(
        Offset(50 + cos(i * pi / 6) * 6, 40 + sin(i * pi / 6) * 6),
        Offset(50 + cos(i * pi / 6) * 11, 40 + sin(i * pi / 6) * 11),
        detail,
      );
    }
  }

  @override
  bool shouldRepaint(_Garment old) => color != old.color;
}

extension _StudioPanels on _Editor {
  Widget assetsPanel() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('PRODUCTS', style: micro.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      const SizedBox(height: 12),
      ImportCard(onImport: () => tool('Photos')),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => tool('Overlay'),
        icon: const Icon(Icons.image_outlined),
        label: const Text('Add overlay'),
      ),
      for (final l in p.layers.where((l) => l.cutout != null))
        ListTile(
          contentPadding: EdgeInsets.zero,
          selected: selectionIds.contains(l.id),
          leading: Image.file(
            l.cutout!.cutoutImage,
            width: 40,
            cacheWidth: 100,
          ),
          title: Text(imageLayerLabel(p, l)),
          subtitle: Text(
            l.type == LayerType.overlay
                ? 'Original background kept'
                : 'Background removed',
            style: const TextStyle(fontSize: 11),
          ),
          trailing: selectionIds.contains(l.id)
              ? Icon(Icons.check_circle, size: 19, color: Theme.of(context).colorScheme.primary)
              : null,
          onTap: () => rebuild(() {
            choose(l);
            panel = 1;
          }),
        ),
      const SizedBox(height: 20),
      Text('TEMPLATES', style: micro.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: .88,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        children: [
          for (final i in order)
            TemplateTile(i, project: p, onTap: () => change(() => template(i))),
        ],
      ),
      const SizedBox(height: 18),
      Text(
        'Your photos stay on this device.',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
      ),
    ],
  );

  Widget inspectorPanel() {
    final l = layer;
    final scheme = Theme.of(context).colorScheme;
    final groupCount = activeLayers.length;
    Widget entry(String name, IconData icon) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, size: 20, color: scheme.primary),
      title: Text(name),
      trailing: const Icon(Icons.chevron_right, size: 18),
      onTap: () => tool(name),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('PROPERTIES', style: micro.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 16),
        if (groupCount > 1) ...[
          ListTile(
            leading: const Icon(Icons.group_work_outlined),
            title: Text('$groupCount layers selected'),
            subtitle: const Text('Move, resize or rotate them together on the canvas.'),
            selected: true,
          ),
        ] else if (l != null) ...[
          if (l.cutout != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Image.file(
                l.cutout!.cutoutImage,
                width: 42,
                cacheWidth: 128,
              ),
              title: Text(
                l.type == LayerType.overlay ? 'Image overlay' : 'Product',
              ),
              subtitle: Text(
                l.type == LayerType.overlay
                    ? 'Original background kept'
                    : 'Transparent cutout',
              ),
            )
          else
            Text(l.text, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final item in [
                ('Position X', l.position.dx),
                ('Position Y', l.position.dy),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: OutlinedButton(
                      onPressed: () async {
                        final v = double.tryParse(
                          await prompt(
                                context,
                                item.$1,
                                item.$2.round().toString(),
                              ) ??
                              '',
                        );
                        if (!mounted || v == null || !v.isFinite) return;
                        change(
                          () => l.position = item.$1.endsWith('X')
                              ? Offset(
                                  v.clamp(0, p.canvasWidth.toDouble()),
                                  l.position.dy,
                                )
                              : Offset(
                                  l.position.dx,
                                  v.clamp(0, p.canvasHeight.toDouble()),
                                ),
                        );
                      },
                      child: Column(
                        children: [
                          Text(item.$1, style: const TextStyle(fontSize: 11)),
                          Text('${item.$2.round()}'),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          entry('Transform', Icons.open_with),
          if (l.cutout != null) ...[
            const Divider(),
            const Text(
              'Adjustments',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Adjustments(key: ValueKey(l.id), apply: (v) => adjust(l, v)),
            if (l.type == LayerType.product)
              entry('Refine', Icons.brush_outlined),
          ],
        ] else
          Text(
            'Select a layer to edit its properties.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        const Divider(),
        const Text(
          'Poster',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        entry('Layers', Icons.layers_outlined),
        entry('Text', Icons.title),
        entry('Background', Icons.palette_outlined),
        entry('Canvas', Icons.aspect_ratio),
        entry('Layout', Icons.dashboard_outlined),
      ],
    );
  }

  Widget frame(Widget canvas, bool wide) {
    if (preview || textEditing || pickingColor) return canvas;
    if (wide) {
      return Row(
        children: [
          SizedBox(width: 232, child: assetsPanel()),
          const VerticalDivider(width: 1),
          Expanded(child: canvas),
          const VerticalDivider(width: 1),
          SizedBox(width: 248, child: inspectorPanel()),
        ],
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
          child: Material(
            borderRadius: BorderRadius.circular(26),
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  for (final (i, title) in ['Assets', 'Canvas', 'Inspector'].indexed)
                    Expanded(
                      child: Semantics(
                        selected: panel == i,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: () => rebuild(() => panel = i),
                          child: AnimatedContainer(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.center,
                            height: 44,
                            decoration: BoxDecoration(
                              color: panel == i
                                  ? Theme.of(context).colorScheme.secondaryContainer
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(panel == i ? 22 : 15),
                            ),
                            child: Text(
                              title,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: panel == i
                                    ? Theme.of(context).colorScheme.onSecondaryContainer
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: switch (panel) {
            0 => assetsPanel(),
            2 => inspectorPanel(),
            _ => canvas,
          },
        ),
      ],
    );
  }
}

class Adjustments extends StatefulWidget {
  final ValueChanged<List<double>> apply;
  const Adjustments({required this.apply, super.key});
  @override
  State<Adjustments> createState() => _Adjustments();
}

class _Adjustments extends State<Adjustments> {
  final values = List<double>.filled(7, 0);
  static const labels = [
    'Brightness',
    'Contrast',
    'Sharpness',
    'Exposure',
    'Saturation',
    'White balance',
    'Shadows',
  ];
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (int i = 0; i < values.length; i++) ...[
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                labels[i],
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
            Text(
              '${(values[i] * 100).round()}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context)
              .copyWith(overlayShape: SliderComponentShape.noOverlay),
          child: Slider(
            padding: const EdgeInsets.symmetric(vertical: 9),
            value: values[i],
            min: i == 2 ? 0 : -1,
            onChanged: (v) => setState(() => values[i] = v),
          ),
        ),
      ],
      const SizedBox(height: 8),
      FilledButton(
        onPressed: () {
          widget.apply(List.of(values));
          setState(() => values.fillRange(0, 7, 0));
        },
        child: const Text('Apply adjustments'),
      ),
    ],
  );
}
