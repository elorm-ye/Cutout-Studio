import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show LicenseRegistry, LicenseEntryWithLineBreaks, TargetPlatform, defaultTargetPlatform;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'app_updates_screen.dart';
import 'studio_theme.dart';
export 'studio_theme.dart' show studioTheme;
import 'services/app_update_service.dart';
import 'models/product_cutout.dart';
import 'models/project.dart';
import 'services/project_storage.dart';
import 'utils/constants.dart';
part 'editor.dart';
part 'tools.dart';
part 'studio.dart';

const native = MethodChannel('studio');
final store = ProjectStorage();
String id() => DateTime.now().microsecondsSinceEpoch.toString();
Project newProject() => Project(
  id: id(),
  name: 'Poster ${DateTime.now().toString().substring(0, 16)}',
  createdAt: DateTime.now(),
  updatedAt: DateTime.now(),
  canvasWidth: 1080,
  canvasHeight: 1080,
  backgroundColor: Colors.transparent,
  layers: [],
);
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final file in [
      'inter-OFL',
      'anton-OFL',
      'playfairdisplay-OFL',
      'U2Net-LICENSE',
      'onnxruntime-LICENSE',
    ]) {
      yield LicenseEntryWithLineBreaks([
        file.split('-').first,
      ], await rootBundle.loadString('assets/$file.txt'));
    }
  });
  PaintingBinding.instance.imageCache.maximumSizeBytes = 48000000;
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const CutoutStudioApp());

}

class CutoutStudioApp extends StatefulWidget {
  const CutoutStudioApp({super.key});

  @override
  State<CutoutStudioApp> createState() => _CutoutStudioAppState();
}

class _CutoutStudioAppState extends State<CutoutStudioApp>
    with WidgetsBindingObserver {
  Color? _seed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPalette();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshPalette();
  }

  @override
  void didChangePlatformBrightness() => _refreshPalette();

  Future<void> _refreshPalette() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      // Widget tests and older/non-Android platforms get the brand fallback.
      return;
    }
    Color? color;
    try {
      final argb = await studioThemeChannel.invokeMethod<int>('wallpaperSeed');
      if (argb != null) color = Color(argb & 0xffffffff);
    } on PlatformException {
      // The appearance channel is optional; never block editing.
    } on MissingPluginException {
      // Android 11 and earlier fall back to mint as well.
    }
    if (mounted && color != _seed) setState(() => _seed = color);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Cutout Studio',
    theme: studioTheme(brightness: Brightness.light, dynamicSeed: _seed),
    darkTheme: studioTheme(brightness: Brightness.dark, dynamicSeed: _seed),
    themeMode: ThemeMode.system,
    home: const Home(),
  );
}

Future<ProductCutout> cut(
  String path, [
  double threshold = .5,
  List<List<double>>? strokes,
]) async {
  final r = (await native.invokeListMethod<dynamic>('cut', {
    'path': path,
    'threshold': threshold,
    'strokes': strokes,
  }))!;
  final rect = Rect.fromLTRB(
    r[4].toDouble(),
    r[5].toDouble(),
    r[6].toDouble(),
    r[7].toDouble(),
  );
  return ProductCutout(
    id: id(),
    originalImage: File(r[0]),
    cutoutImage: File(r[1]),
    originalSize: Size(r[2].toDouble(), r[3].toDouble()),
    cutoutSize: rect.size,
    productBounds: rect,
    maskThreshold: threshold,
    maskStrokes: strokes ?? const [],
  );
}

/// Decode a full image and persist an editable copy without running ONNX.
Future<ProductCutout> loadOverlayImage(String path) async {
  final buffer = await ui.ImmutableBuffer.fromFilePath(path);
  try {
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      // Match product import's working resolution limit, but do not crop,
      // segment, recolor, or otherwise remove any background pixels.
      final ratio = min(1.0, 2048 / max(descriptor.width, descriptor.height));
      final codec = await descriptor.instantiateCodec(
        targetWidth: max(1, (descriptor.width * ratio).round()),
        targetHeight: max(1, (descriptor.height * ratio).round()),
      );
      try {
        final frame = await codec.getNextFrame();
        final image = frame.image;
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          if (data == null) throw StateError('Could not decode this image');
          final size = Size(image.width.toDouble(), image.height.toDouble());
          final directory = Directory(
            '${(await getApplicationDocumentsDirectory()).path}/cutout_studio/overlays',
          );
          await directory.create(recursive: true);
          final assetId = id();
          final file = File('${directory.path}/$assetId.png');
          final temp = File('${file.path}.part');
          try {
            await temp.writeAsBytes(
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
              flush: true,
            );
            await temp.rename(file.path);
          } finally {
            if (await temp.exists()) await temp.delete();
          }
          return ProductCutout(
            id: assetId,
            originalImage: file,
            cutoutImage: file,
            originalSize: size,
            cutoutSize: size,
            productBounds: Offset.zero & size,
          );
        } finally {
          image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
}

// Remember overlay mode across Android picker process recreation. A lost
// overlay import must never be silently sent through background removal.
Future<File> pendingImportFile() async => File(
  '${(await getApplicationDocumentsDirectory()).path}/pending_import_kind',
);

void message(BuildContext c, Object text) {
  if (c.mounted) {
    ScaffoldMessenger.of(c)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$text')));
  }
}

Future<List<PosterLayer>> pick(
  BuildContext c, {
  List<XFile>? recovered,
  bool asOverlay = false,
}) async {
  final result = <PosterLayer>[];
  try {
    final List<XFile> files;
    if (recovered != null) {
      files = recovered;
    } else {
      final pending = await pendingImportFile();
      await pending.writeAsString(
        asOverlay ? 'overlay' : 'product',
        flush: true,
      );
      try {
        files = await ImagePicker().pickMultiImage();
      } finally {
        if (await pending.exists()) await pending.delete();
      }
    }
    if (files.isEmpty || !c.mounted) return result;
    final progress = ValueNotifier<int>(0);
    final nav = Navigator.of(c);
    showDialog<void>(
      context: c,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(asOverlay ? 'Adding overlays' : 'Removing backgrounds'),
          content: ValueListenableBuilder(
            valueListenable: progress,
            builder: (_, i, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(value: i / files.length),
                Text('$i of ${files.length} • On device'),
              ],
            ),
          ),
        ),
      ),
    );
    Object? error;
    for (final f in files) {
      try {
        final product = asOverlay
            ? await loadOverlayImage(f.path)
            : await cut(f.path);
        result.add(
          PosterLayer(
            id: id(),
            type: asOverlay ? LayerType.overlay : LayerType.product,
            position: Offset.zero,
            cutout: product,
          ),
        );
      } catch (e) {
        error = e;
      }
      progress.value++;
    }
    if (nav.mounted) nav.pop();
    if (error != null && c.mounted) {
      message(c, '${files.length - result.length} failed: $error');
    }
  } catch (e) {
    if (c.mounted) message(c, e);
  }
  return result;
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> with WidgetsBindingObserver {
  int tab = 0;
  bool busy = true;
  List<Project> projects = [];
  late File prefs;
  int preset = 4;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkForUpdates();
  }

  Future<void> _checkForUpdates() async {
    if (!mounted || busy || ModalRoute.of(context)?.isCurrent != true) return;
    try {
      final check = await AppUpdateService.instance.automaticCheck();
      final update = check?.available;
      if (update == null || !mounted || busy || ModalRoute.of(context)?.isCurrent != true) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Cutout Studio v${update.version} is available'),
        action: SnackBarAction(label: 'View', onPressed: _openUpdates),
      ));
    } catch (_) {
      // No network connection must never block editing.
    }
  }

  void _openUpdates() {
    if (!mounted || busy || ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => const AppUpdatesScreen()));
  }

  Future<void> init() async {
    List<XFile>? recovered;
    var wasOverlay = false;
    try {
      prefs = File('${(await getApplicationDocumentsDirectory()).path}/preset');
      if (await prefs.exists()) {
        preset = int.tryParse(await prefs.readAsString()) ?? 0;
      }
      await refresh();
      final pending = await pendingImportFile();
      wasOverlay =
          await pending.exists() && await pending.readAsString() == 'overlay';
      recovered = (await ImagePicker().retrieveLostData()).files;
      if (await pending.exists()) await pending.delete();
    } catch (e) {
      if (mounted) message(context, e);
    } finally {
      busy = false;
    }
    if (mounted && recovered != null) {
      await create(recovered, null, wasOverlay);
    }
    if (mounted) _checkForUpdates();
  }

  Future<void> refresh() async {
    final list = await store.listProjects();
    if (mounted) setState(() => projects = list);
  }

  Future<void> open(Project p) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => Editor(p)));
    await refresh();
  }

  Future<void> create([
    List<XFile>? files,
    int? style,
    bool asOverlay = false,
  ]) async {
    if (busy) return;
    busy = true;
    final items = await pick(context, recovered: files, asOverlay: asOverlay);
    busy = false;
    if (items.isEmpty || !mounted) return;
    final size = kCanvasPresets[preset];
    final p = newProject()
      ..canvasWidth = size.width
      ..canvasHeight = size.height;
    if (asOverlay) {
      addOverlayLayers(p, items);
    } else {
      p.layers = items;
    }
    if (style == null) {
      arrange(p, 0);
    } else {
      applyTemplate(p, style);
    }
    await open(p);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: tab == 0
          ? const StudioBrand()
          : Text(
              [
                'Cutout Studio',
                'Create Poster',
                'My Projects',
                'Settings',
              ][tab],
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: -.8,
              ),
            ),
      actions: const [LocalBadge(), SizedBox(width: 16)],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (i) {
        if (i == 1) {
          create();
        } else {
          setState(() => tab = i);
        }
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.add_box_outlined),
          selectedIcon: Icon(Icons.add_box_rounded),
          label: 'Create Poster',
        ),
        NavigationDestination(
          icon: Icon(Icons.folder_outlined),
          selectedIcon: Icon(Icons.folder_rounded),
          label: 'My Projects',
        ),
        NavigationDestination(
          icon: Icon(Icons.tune_outlined),
          selectedIcon: Icon(Icons.tune_rounded),
          label: 'Settings',
        ),
      ],
    ),
    body: AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: ListView(
      key: ValueKey(tab),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        if (tab == 3) ...[
          Text(
            'Default canvas',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < kCanvasPresets.length - 1; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: ListTile(
              selected: i == preset,
              leading: Icon(i == preset
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked),
              title: Text(kCanvasPresets[i].name),
              onTap: () async {
                await prefs.writeAsString('$i');
                if (mounted) setState(() => preset = i);
              },
            ),
            ),
          const Divider(height: 32),
          const ListTile(
            leading: Icon(Icons.lock_outline),
            title: Text('Offline processing'),
            subtitle: Text(
              'Photos and editable copies stay on this phone. Deleting a poster removes its layout. Shared cutouts remain in app storage until app data is cleared.',
            ),
          ),
          if (defaultTargetPlatform == TargetPlatform.android)
            ListTile(
              leading: const Icon(Icons.system_update_outlined),
              title: const Text('App updates'),
              subtitle: const Text('Check and install verified updates'),
              onTap: _openUpdates,
            ),
          ListTile(
            title: const Text('Open source notices'),
            onTap: () =>
                showLicensePage(context: context, applicationName: kAppName),
          ),
        ] else ...[
          if (tab == 0) ...[
            ImportCard(onImport: create, home: true),
            const SizedBox(height: 24),
            Text('TEMPLATES', style: micro.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 12),
            SizedBox(
              height: 182,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: order.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, index) {
                  final i = order[index];
                  return SizedBox(
                    width: 136,
                    child: TemplateTile(i, onTap: () => create(null, i)),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            Text('RECENT PROJECTS', style: micro.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
          if (projects.isEmpty)
            const ListTile(
              leading: Icon(Icons.folder_open_outlined),
              title: Text('No saved posters yet.'),
              subtitle: Text('Your saved editable posters appear here.'),
            ),
          for (final p in projects.take(tab == 0 ? 4 : projects.length))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: ListTile(
              tileColor: Theme.of(context).colorScheme.surfaceContainer,
              leading: SizedBox.square(
                dimension: 56,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: ColoredBox(
                    color: p.backgroundColor,
                    child: FittedBox(child: art(p, thumbnail: true)),
                  ),
                ),
              ),
              title: Text(p.name),
              subtitle: Text('${p.canvasWidth} × ${p.canvasHeight}'),
              onTap: () => open(p),
              trailing: IconButton(
                tooltip: 'Delete project',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: Text('Delete ${p.name}?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(c),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(c, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      ) ==
                      true) {
                    await store.deleteProject(p.id);
                    await refresh();
                  }
                },
              ),
            ),
            ),
        ],
      ],
      ),
    ),
  );
}
