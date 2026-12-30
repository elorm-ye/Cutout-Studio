library;

import 'dart:io';

import 'package:flutter/material.dart';

/// A single product that has been background-removed and extracted with a
/// transparent background. Represents one layer-able item on the poster canvas.
class ProductCutout {
  String id;
  File originalImage; // source photo from gallery
  File cutoutImage; // transparent PNG result (RGBA)
  Size originalSize; // size of the source photo
  Size cutoutSize; // size of the cutout image
  Rect productBounds; // detected product bounding box in source photo
  double maskConfidence; // segmentation confidence (0-1)
  final double maskThreshold;
  // Each stroke stores source x, y, radius and restore (1) / erase (0).
  final List<List<double>> maskStrokes;

  // Transform state on the canvas.
  Offset position; // centre position on canvas
  double scale; // relative scale (1.0 = natural)
  double rotation; // degrees
  int zIndex; // layer order (higher = on top)

  // Mirror / flip state.
  bool flipHorizontal;
  bool flipVertical;

  ProductCutout({
    required this.id,
    required this.originalImage,
    required this.cutoutImage,
    required this.originalSize,
    required this.cutoutSize,
    required this.productBounds,
    this.maskConfidence = 0.0,
    this.maskThreshold = .5,
    List<List<double>> maskStrokes = const [],
    Offset? position,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.zIndex = 0,
    this.flipHorizontal = false,
    this.flipVertical = false,
  }) : position = position ?? Offset.zero,
       maskStrokes = List.unmodifiable(
         maskStrokes.map((stroke) => List<double>.unmodifiable(stroke)),
       );

  /// Create a deep copy with a new id (for duplicate).
  ProductCutout copyWith({
    String? id,
    File? originalImage,
    File? cutoutImage,
    Size? originalSize,
    Size? cutoutSize,
    Rect? productBounds,
    double? maskConfidence,
    double? maskThreshold,
    List<List<double>>? maskStrokes,
    Offset? position,
    double? scale,
    double? rotation,
    int? zIndex,
    bool? flipHorizontal,
    bool? flipVertical,
  }) {
    return ProductCutout(
      id: id ?? this.id,
      originalImage: originalImage ?? this.originalImage,
      cutoutImage: cutoutImage ?? this.cutoutImage,
      originalSize: originalSize ?? this.originalSize,
      cutoutSize: cutoutSize ?? this.cutoutSize,
      productBounds: productBounds ?? this.productBounds,
      maskConfidence: maskConfidence ?? this.maskConfidence,
      maskThreshold: maskThreshold ?? this.maskThreshold,
      maskStrokes: maskStrokes ?? this.maskStrokes,
      position: position ?? this.position,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      zIndex: zIndex ?? this.zIndex,
      flipHorizontal: flipHorizontal ?? this.flipHorizontal,
      flipVertical: flipVertical ?? this.flipVertical,
    );
  }

  /// Bounding box of this cutout on the canvas (centred at [position]).
  Rect get canvasBounds {
    final w = cutoutSize.width * scale;
    final h = cutoutSize.height * scale;
    return Rect.fromCenter(center: position, width: w, height: h);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'originalImagePath': originalImage.path,
      'cutoutImagePath': cutoutImage.path,
      'originalSizeWidth': originalSize.width,
      'originalSizeHeight': originalSize.height,
      'cutoutSizeWidth': cutoutSize.width,
      'cutoutSizeHeight': cutoutSize.height,
      'productBoundsLeft': productBounds.left,
      'productBoundsTop': productBounds.top,
      'productBoundsRight': productBounds.right,
      'productBoundsBottom': productBounds.bottom,
      'maskConfidence': maskConfidence,
      'maskThreshold': maskThreshold,
      'maskStrokes': maskStrokes,
      'positionDx': position.dx,
      'positionDy': position.dy,
      'scale': scale,
      'rotation': rotation,
      'zIndex': zIndex,
      'flipHorizontal': flipHorizontal ? 1 : 0,
      'flipVertical': flipVertical ? 1 : 0,
    };
  }

  factory ProductCutout.fromJson(Map<String, dynamic> json) {
    return ProductCutout(
      id: json['id'] as String,
      originalImage: File(json['originalImagePath'] as String),
      cutoutImage: File(json['cutoutImagePath'] as String),
      originalSize: Size(
        (json['originalSizeWidth'] as num).toDouble(),
        (json['originalSizeHeight'] as num).toDouble(),
      ),
      cutoutSize: Size(
        (json['cutoutSizeWidth'] as num).toDouble(),
        (json['cutoutSizeHeight'] as num).toDouble(),
      ),
      productBounds: Rect.fromLTWH(
        (json['productBoundsLeft'] as num).toDouble(),
        (json['productBoundsTop'] as num).toDouble(),
        (json['productBoundsRight'] as num).toDouble() -
            (json['productBoundsLeft'] as num).toDouble(),
        (json['productBoundsBottom'] as num).toDouble() -
            (json['productBoundsTop'] as num).toDouble(),
      ),
      maskConfidence: (json['maskConfidence'] as num).toDouble(),
      maskThreshold: (json['maskThreshold'] as num?)?.toDouble() ?? .5,
      maskStrokes: (json['maskStrokes'] as List? ?? const [])
          .map(
            (stroke) =>
                (stroke as List).map((v) => (v as num).toDouble()).toList(),
          )
          .toList(),
      position: Offset(
        (json['positionDx'] as num).toDouble(),
        (json['positionDy'] as num).toDouble(),
      ),
      scale: (json['scale'] as num).toDouble(),
      rotation: (json['rotation'] as num).toDouble(),
      zIndex: json['zIndex'] as int,
      flipHorizontal: (json['flipHorizontal'] as int) == 1,
      flipVertical: (json['flipVertical'] as int) == 1,
    );
  }
}

// Append new layer types so existing serialized indices remain valid.
enum LayerType { product, text, overlay }

/// A poster layer: a product cutout, text, or an unsegmented image overlay.
class PosterLayer {
  String id;
  LayerType type;
  Offset position;
  double scale;
  double rotation;
  int zIndex;
  bool flipHorizontal;
  bool flipVertical;

  // Optional editor-only group ID. Older project JSON omits this key.
  String? groupId;

  // Shared image data for products and overlays. Overlay bounds cover the full image.
  ProductCutout? cutout;

  // Text layer fields
  String text;
  String fontFamily;
  double fontSize;
  Color textColor;
  TextAlign textAlign;
  double letterSpacing;
  FontStyle fontStyle;
  FontWeight fontWeight;
  bool textBold;
  bool textItalic;

  PosterLayer({
    required this.id,
    required this.type,
    required this.position,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.zIndex = 0,
    this.flipHorizontal = false,
    this.flipVertical = false,
    this.cutout,
    this.groupId,
    this.text = '',
    this.fontFamily = 'Inter',
    this.fontSize = 32.0,
    this.textColor = const Color(0xFF000000),
    this.textAlign = TextAlign.center,
    this.letterSpacing = 0.0,
    this.fontStyle = FontStyle.normal,
    this.fontWeight = FontWeight.normal,
    this.textBold = false,
    this.textItalic = false,
  });

  PosterLayer copyWith({
    String? id,
    LayerType? type,
    Offset? position,
    double? scale,
    double? rotation,
    int? zIndex,
    bool? flipHorizontal,
    bool? flipVertical,
    ProductCutout? cutout,
    String? groupId,
    String? text,
    String? fontFamily,
    double? fontSize,
    Color? textColor,
    TextAlign? textAlign,
    double? letterSpacing,
    FontStyle? fontStyle,
    FontWeight? fontWeight,
    bool? textBold,
    bool? textItalic,
  }) {
    return PosterLayer(
      id: id ?? this.id,
      type: type ?? this.type,
      position: position ?? this.position,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      zIndex: zIndex ?? this.zIndex,
      flipHorizontal: flipHorizontal ?? this.flipHorizontal,
      flipVertical: flipVertical ?? this.flipVertical,
      cutout: cutout ?? this.cutout,
      groupId: groupId ?? this.groupId,
      text: text ?? this.text,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      textColor: textColor ?? this.textColor,
      textAlign: textAlign ?? this.textAlign,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      fontStyle: fontStyle ?? this.fontStyle,
      fontWeight: fontWeight ?? this.fontWeight,
      textBold: textBold ?? this.textBold,
      textItalic: textItalic ?? this.textItalic,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.index,
      'positionDx': position.dx,
      'positionDy': position.dy,
      'scale': scale,
      'rotation': rotation,
      'zIndex': zIndex,
      'flipHorizontal': flipHorizontal ? 1 : 0,
      'flipVertical': flipVertical ? 1 : 0,
      'cutout': cutout?.toJson(),
      if (groupId != null) 'groupId': groupId,
      'text': text,
      'fontFamily': fontFamily,
      'fontSize': fontSize,
      'textColor': textColor.toARGB32(),
      'textAlign': textAlign.index,
      'letterSpacing': letterSpacing,
      'fontStyle': fontStyle.index,
      'fontWeight': fontWeight.value ~/ 100 - 1,
      'textBold': textBold ? 1 : 0,
      'textItalic': textItalic ? 1 : 0,
    };
  }

  factory PosterLayer.fromJson(Map<String, dynamic> json) {
    return PosterLayer(
      id: json['id'] as String,
      type: LayerType.values[json['type'] as int],
      position: Offset(
        (json['positionDx'] as num).toDouble(),
        (json['positionDy'] as num).toDouble(),
      ),
      scale: (json['scale'] as num).toDouble(),
      rotation: (json['rotation'] as num).toDouble(),
      zIndex: json['zIndex'] as int,
      flipHorizontal: (json['flipHorizontal'] as int) == 1,
      flipVertical: (json['flipVertical'] as int) == 1,
      groupId: json['groupId'] as String?,
      text: json['text'] as String? ?? '',
      fontFamily: json['fontFamily'] as String? ?? 'Inter',
      fontSize: (json['fontSize'] as num).toDouble(),
      textColor: Color(json['textColor'] as int? ?? 0xFF000000),
      textAlign:
          TextAlign.values[(json['textAlign'] as int? ?? 0).clamp(
            0,
            TextAlign.values.length - 1,
          )],
      letterSpacing: (json['letterSpacing'] as num? ?? 0).toDouble(),
      fontStyle:
          FontStyle.values[(json['fontStyle'] as int? ?? 0).clamp(
            0,
            FontStyle.values.length - 1,
          )],
      fontWeight:
          FontWeight.values[(json['fontWeight'] as int? ?? 0).clamp(
            0,
            FontWeight.values.length - 1,
          )],
      textBold: (json['textBold'] as int? ?? 0) == 1,
      textItalic: (json['textItalic'] as int? ?? 0) == 1,
      cutout: json['cutout'] != null
          ? ProductCutout.fromJson(Map<String, dynamic>.from(json['cutout']))
          : null,
    );
  }
}
