library;

import 'package:flutter/material.dart';

/// Cutout Studio — offline AI product poster maker.
///
/// All image processing, background removal, editing, rendering and exporting
/// happens locally on the device. No cloud APIs, no subscriptions, no internet
/// required after installation.

const String kAppName = 'Cutout Studio';

/// Preset canvas sizes for export (width x height in pixels).
class CanvasPreset {
  final String name;
  final int width;
  final int height;
  CanvasPreset(this.name, this.width, this.height);
}

List<CanvasPreset> kCanvasPresets = [
  CanvasPreset('Instagram Post', 1080, 1080),
  CanvasPreset('Instagram Story', 1080, 1920),
  CanvasPreset('WhatsApp Status', 1080, 1920),
  CanvasPreset('Square Ad', 1080, 1080),
  CanvasPreset('4:5 Portrait', 800, 1000),
  CanvasPreset('Custom', 1080, 1080),
];

/// Preset background colours.
class PaletteColor {
  final String name;
  final Color color;
  PaletteColor(this.name, this.color);
}

List<PaletteColor> kPaletteColors = [
  PaletteColor('White', const Color(0xFFFFFFFF)),
  PaletteColor('Beige', const Color(0xFFF5F1EA)),
  PaletteColor('Cream', const Color(0xFFFDF6EC)),
  PaletteColor('Grey', const Color(0xFFE5E5E5)),
  PaletteColor('Light Grey', const Color(0xFFD9D9D9)),
  PaletteColor('Black', const Color(0xFF1A1A1A)),
  PaletteColor('Pastel Pink', const Color(0xFFFCECEC)),
  PaletteColor('Pastel Mint', const Color(0xFFE7F5F1)),
  PaletteColor('Pastel Lavender', const Color(0xFFF4F0FA)),
];

/// Default sample texts used in templates.
List<String> kSampleTexts = [
  'AVAILABLE ON PRE-ORDER',
  'GHC 250',
  'LIMITED STOCK',
  'NEW COLLECTION',
  'SHOP NOW',
];

/// Poster template definitions.
class PosterTemplate {
  final String id;
  final String name;
  final String description;
  final Color backgroundColor;
  final bool useTexture;
  final List<String> sampleTexts;

  PosterTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.backgroundColor,
    this.useTexture = false,
    this.sampleTexts = const [],
  });
}

List<PosterTemplate> kTemplates = [
  PosterTemplate(
    id: 'minimal_beige',
    name: 'Minimal Beige',
    description: 'Clean product catalogue look',
    backgroundColor: const Color(0xFFF5F1EA),
    sampleTexts: ['NEW COLLECTION', 'SHOP NOW'],
  ),
  PosterTemplate(
    id: 'luxury_grey',
    name: 'Luxury Grey',
    description: 'Premium product showcase',
    backgroundColor: const Color(0xFFD9D9D9),
    sampleTexts: ['LIMITED STOCK', 'AVAILABLE ON PRE-ORDER'],
  ),
  PosterTemplate(
    id: 'clean_white',
    name: 'Clean White',
    description: 'White-background product advertisement',
    backgroundColor: const Color(0xFFFFFFFF),
    sampleTexts: ['GHC 250', 'NEW COLLECTION'],
  ),
  PosterTemplate(
    id: 'minimalist_preorder',
    name: 'Fashion Pre-Order',
    description: 'Minimalist fashion pre-order poster',
    backgroundColor: const Color(0xFFFDF6EC),
    sampleTexts: ['AVAILABLE ON PRE-ORDER', 'LIMITED STOCK'],
  ),
  PosterTemplate(
    id: 'fashion_collage',
    name: 'Fashion Collage',
    description: 'Multi-product fashion collage',
    backgroundColor: const Color(0xFFFFFFFF),
    sampleTexts: ['NEW COLLECTION', 'SHOP NOW'],
  ),
  PosterTemplate(
    id: 'watch_collection',
    name: 'Watch Collection',
    description: 'Watch collection advertisement',
    backgroundColor: const Color(0xFF1A1A1A),
    sampleTexts: ['LIMITED STOCK', 'GHC 250'],
  ),
  PosterTemplate(
    id: 'clothing_promo',
    name: 'Clothing Promo',
    description: 'Clothing promotional poster',
    backgroundColor: const Color(0xFFF5F1EA),
    sampleTexts: ['NEW COLLECTION', 'SHOP NOW'],
  ),
  PosterTemplate(
    id: 'streetwear',
    name: 'Streetwear',
    description: 'After Hours • Editorial drop',
    backgroundColor: const Color(0xffebe4d2),
    sampleTexts: [
      'INDEPENDENT STREETWEAR',
      'VOL. 01',
      'AFTER HOURS',
      'THE STREETWEAR EDIT',
      'AVAILABLE ON PRE-ORDER',
      'LIMITED STOCK / DROP 01',
      'GHC 250',
    ],
  ),
];
