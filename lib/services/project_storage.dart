library;

import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'package:cutout_studio/models/product_cutout.dart';
import 'package:cutout_studio/models/project.dart';

/// Persists poster projects locally on the device (JSON). Nothing leaves the
/// device — no cloud, no analytics, no network.
class ProjectStorage {
  Directory? _dir;

  Future<Directory> get _directory async {
    if (_dir != null) return _dir!;
    final dir = Directory(
      '${(await getApplicationDocumentsDirectory()).path}/cutout_studio/projects',
    );
    if (!await dir.exists()) await dir.create(recursive: true);
    _dir = dir;
    return dir;
  }

  Future<List<Project>> listProjects() async {
    final dir = await _directory;
    if (!await dir.exists()) return [];
    final files = dir.listSync().whereType<File>();
    final projects = <Project>[];
    for (final file in files) {
      if (file.path.endsWith('.json')) {
        try {
          final json = await file.readAsString();
          projects.add(Project.fromJsonString(json));
        } catch (_) {
          // Skip corrupt project files.
        }
      }
    }
    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return projects;
  }

  Future<Project> saveProject(Project project) async {
    final now = DateTime.now();
    final p = project.copyWith(updatedAt: now);
    final dir = await _directory;
    final file = File('${dir.path}/${p.id}.json');
    final tmp = File('${file.path}.part');
    await tmp.writeAsString(p.toJsonString(), flush: true);
    await tmp.rename(file.path);
    return p;
  }

  Future<Project?> loadProject(String id) async {
    final dir = await _directory;
    final file = File('${dir.path}/$id.json');
    if (!await file.exists()) return null;
    final json = await file.readAsString();
    return Project.fromJsonString(json);
  }

  Future<void> deleteProject(String id) async {
    final dir = await _directory;
    final file = File('${dir.path}/$id.json');
    if (await file.exists()) await file.delete();
  }

  Future<int> projectCount() async => (await listProjects()).length;
}

extension on Project {
  Project copyWith({DateTime? updatedAt}) {
    return Project(
        id: id,
        name: name,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        canvasWidth: canvasWidth,
        canvasHeight: canvasHeight,
        backgroundColor: backgroundColor,
        layers: List<PosterLayer>.from(layers),
      )
      ..layout = layout
      ..style = style
      ..texture = texture
      ..margin = margin
      ..gap = gap;
  }
}
