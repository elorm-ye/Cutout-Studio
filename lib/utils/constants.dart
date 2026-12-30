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
  PaletteColor('Pure Black', const Color(0xFF000000)),
  PaletteColor('Charcoal', const Color(0xFF343434)),
  PaletteColor('Slate', const Color(0xFF64748B)),
  PaletteColor('Silver', const Color(0xFFBFC5CB)),
  PaletteColor('Taupe', const Color(0xFF918477)),
  PaletteColor('Sand', const Color(0xFFD9C19D)),
  PaletteColor('Brown', const Color(0xFF795548)),
  PaletteColor('Espresso', const Color(0xFF422D27)),
  PaletteColor('Red', const Color(0xFFEF4444)),
  PaletteColor('Crimson', const Color(0xFFB91C1C)),
  PaletteColor('Burgundy', const Color(0xFF800020)),
  PaletteColor('Coral', const Color(0xFFF97373)),
  PaletteColor('Orange', const Color(0xFFF97316)),
  PaletteColor('Burnt Orange', const Color(0xFFC2410C)),
  PaletteColor('Peach', const Color(0xFFFFDAB9)),
  PaletteColor('Gold', const Color(0xFFD4AF37)),
  PaletteColor('Yellow', const Color(0xFFFACC15)),
  PaletteColor('Lemon', const Color(0xFFFDF08C)),
  PaletteColor('Olive', const Color(0xFF777D36)),
  PaletteColor('Lime', const Color(0xFFA3E635)),
  PaletteColor('Green', const Color(0xFF22C55E)),
  PaletteColor('Forest Green', const Color(0xFF166534)),
  PaletteColor('Emerald', const Color(0xFF059669)),
  PaletteColor('Sage', const Color(0xFFA7B6A0)),
  PaletteColor('Turquoise', const Color(0xFF2DD4BF)),
  PaletteColor('Teal', const Color(0xFF0F766E)),
  PaletteColor('Cyan', const Color(0xFF06B6D4)),
  PaletteColor('Sky Blue', const Color(0xFF38BDF8)),
  PaletteColor('Royal Blue', const Color(0xFF2563EB)),
  PaletteColor('Navy', const Color(0xFF172554)),
  PaletteColor('Periwinkle', const Color(0xFFA5B4FC)),
  PaletteColor('Indigo', const Color(0xFF4F46E5)),
  PaletteColor('Violet', const Color(0xFF8B5CF6)),
  PaletteColor('Purple', const Color(0xFF6B21A8)),
  PaletteColor('Lilac', const Color(0xFFD8B4FE)),
  PaletteColor('Magenta', const Color(0xFFDB2777)),
  PaletteColor('Hot Pink', const Color(0xFFEC4899)),
  PaletteColor('Rose', const Color(0xFFBE123C)),
  PaletteColor('Dusty Pink', const Color(0xFFD8A7B1)),
  PaletteColor('Blush', const Color(0xFFFFD6E1)),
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
