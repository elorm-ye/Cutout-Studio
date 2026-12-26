# Cutout Studio

An Android 10+ Flutter editor for making product posters from local photos. The app has no Internet permission. The Android picker grants access to selected files; MediaStore writes to **Pictures/Cutout Studio**. No camera or broad storage permissions are required.

## Build and install

Tested with Flutter 3.47.1, Dart 3.13.1, JDK 17, Android SDK 36 and NDK 28.2.13676358. Install the Android SDK command-line tools and run `flutter doctor` first. The build machine needs package access on its first build; the installed app does not.

```sh
flutter pub get
flutter analyze --no-pub
flutter test --no-pub --coverage
flutter build apk --debug --split-per-abi
adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-debug.apk
```

Use `app-armeabi-v7a-debug.apk` for 32-bit ARM or `app-x86_64-debug.apk` for an Intel emulator. For a universal APK, run `flutter build apk --debug` and install `build/app/outputs/flutter-apk/app-debug.apk`. Build products stay outside version control. Debug builds omit INTERNET too, so the Flutter VM service cannot open a debugging socket. Install with adb and launch from the app drawer. Configure production signing before distribution.

## Edit a poster

1. Choose **Create New Poster**. Use local photos; long-press or use Select all for a batch. Imported files are processed serially on a worker thread.
2. Start with a transparent canvas, or choose a template from Home or **Assets**. New installations default to 800 × 1000 portrait. Use the aspect ratio menu above the canvas to change size (256–4096 pixels per side, up to 12 MP). **Layout** controls arrangement, margins and gaps.
3. On phones, switch between **Assets**, **Canvas** and **Inspector**. At 960 logical pixels or wider the panels sit alongside the canvas. Drag a layer, or use two fingers to scale and rotate. Tap × to clear selection and reveal zoom controls. Use the fit icon to reset zoom. Swipe the phone tool strip horizontally for additional tools.
4. For difficult products use **Refine** to change the threshold, erase or restore. This starts from the original photo, so refine before applying **Adjust**. Use Undo to recover a previous edit. Templates replace their sample captions; separately added text is preserved.
5. Tap Save to name a project. Leaving without saving discards changes. Use Preview and download PNG or JPG. Transparent areas become white in JPG. Select a product for **Cutout PNG**.

## Implementation

- `lib/main.dart`, `studio.dart`, `editor.dart` and `tools.dart`: [Figma Make reference](https://www.figma.com/make/HmUtZo36bGnM2XrZVdZLID/Offline-Poster-Maker) adapted with the [shadcn_ui](https://pub.dev/packages/shadcn_ui) Flutter port and Material widgets. The Streetwear template uses bundled Anton for its editable headline and price. Preview and export share one canvas; guides and the checkerboard stay outside the export.
- `lib/models` and `lib/services`: local JSON documents referencing persistent app-private originals and PNGs. Deleting a document retains shared assets. Clearing app data removes all projects and internal photos. Gallery exports survive.
- `android/app/src/main/kotlin/.../MainActivity.kt`: Android ImageDecoder, ONNX Runtime CPU inference, mask editing, enhancement and MediaStore. Source decoding is capped at 2048 pixels on the long side. Content-based keys reuse masks and cutouts.
- `android/app/src/main/assets/u2netp.onnx`: [U²-NetP](https://github.com/xuebinqin/U-2-Net) obtained from [rembg](https://github.com/danielgatis/rembg/releases/download/v0.0.0/u2netp.onnx). It predicts salient foreground at 320 × 320. Separate photos work best. People wearing clothes, reflections, multiple subjects and fine straps may need manual edits. Inter and Playfair Display are bundled locally. License texts are under `assets/`.

## Verification

`flutter test --no-pub --coverage` exercises packaging, project persistence, navigation, layouts, text, layer transforms, refinement UI and history. Widget tests use platform-channel fixtures. `tool/check_model.py` is an optional desktop inference check (Python, Pillow, numpy, onnxruntime); pass local image paths. It writes `<input>.cut.png` alongside each image.

Android 11 x86_64 emulator: enabled airplane mode and disabled Wi-Fi, imported four local photos (handbag, two watches, worn shirt and sneaker), applied Minimal Beige, saved, stopped and relaunched the app, reopened the document, and exported a 1080 × 1080 PNG and JPG plus a transparent sneaker PNG. Compared the poster with preview visually. The watch revealed a low-resolution refinement offset, reproduced by a failing image-fit assertion. After fixing both image fits, reinstalled and checked Restore on the watch strap. The general model retained the person wearing the shirt and missed strap details. Physical phone speed, memory limits on large batches and exhaustive product accuracy remain unverified.
