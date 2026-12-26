library;

import 'dart:convert';

import 'package:flutter/material.dart';

import 'product_cutout.dart';

/// A saved poster project, stored locally on the device as JSON.
class Project {
  String id;
  String name;
  DateTime createdAt;
  DateTime updatedAt;
  int canvasWidth;
  int canvasHeight;
  Color backgroundColor;
  List<PosterLayer> layers;
  int texture = 0, layout = 0, style = -1;
  double margin = .06, gap = .035;

  Project({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.canvasWidth,
    required this.canvasHeight,
    this.backgroundColor = const Color(0xFFFFFFFF),
    required this.layers,
  });

  PosterLayer? getLayer(String id) => layers.firstWhere(
    (l) => l.id == id,
    orElse: () => throw StateError('Layer $id not found'),
  );

  void removeLayer(String id) => layers.removeWhere((l) => l.id == id);

  void moveLayerToTop(String id) {
    final idx = layers.indexWhere((l) => l.id == id);
    if (idx < 0) return;
    final layer = layers.removeAt(idx);
    layer.zIndex = layers.isEmpty
        ? 0
        : layers.fold(0, (m, l) => l.zIndex > m ? l.zIndex : m) + 1;
    layers.add(layer);
    layers.sort((a, b) => a.zIndex.compareTo(b.zIndex));
  }

  int nextZIndex() => layers.isEmpty
      ? 0
      : layers.fold(0, (m, l) => l.zIndex > m ? l.zIndex : m) + 1;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'canvasWidth': canvasWidth,
      'canvasHeight': canvasHeight,
      'backgroundColor': backgroundColor.toARGB32(),
      'texture': texture,
      'layout': layout,
      'style': style,
      'margin': margin,
      'gap': gap,
      'layers': layers.map((l) => l.toJson()).toList(),
    };
  }

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
        id: json['id'] as String,
        name: json['name'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        canvasWidth: json['canvasWidth'] as int,
        canvasHeight: json['canvasHeight'] as int,
        backgroundColor: Color(json['backgroundColor'] as int? ?? 0xFFFFFFFF),
        layers: (json['layers'] as List? ?? [])
            .map((e) => PosterLayer.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      )
      ..texture = json['texture'] ?? 0
      ..layout = json['layout'] ?? 0
      ..style = json['style'] ?? -1
      ..margin = json['margin'] ?? .06
      ..gap = json['gap'] ?? .035;
  }

  String toJsonString() => jsonEncode(toJson());

  factory Project.fromJsonString(String s) =>
      Project.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
