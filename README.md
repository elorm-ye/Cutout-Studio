<div align="center">

<img src="docs/images/readme-hero.svg" alt="Cutout Studio — Offline background removal & product posters" width="100%">

<br>

<a href="https://github.com/elorm-ye/Cutout-Studio/releases/latest/download/cutout-studio.apk"><img src="docs/images/download-android.svg" alt="Download the latest Android APK" width="296"></a>

[![Latest release](https://img.shields.io/github/v/release/elorm-ye/Cutout-Studio?style=flat-square&label=release)](https://github.com/elorm-ye/Cutout-Studio/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/elorm-ye/Cutout-Studio/total?style=flat-square&label=downloads)](https://github.com/elorm-ye/Cutout-Studio/releases)
[![CI](https://img.shields.io/github/actions/workflow/status/elorm-ye/Cutout-Studio/ci.yml?branch=main&style=flat-square&label=build)](https://github.com/elorm-ye/Cutout-Studio/actions/workflows/ci.yml)
[![Stars](https://img.shields.io/github/stars/elorm-ye/Cutout-Studio?style=flat-square&label=stars)](https://github.com/elorm-ye/Cutout-Studio/stargazers)

[Features](#features) · [Install](#download--install) · [Screenshots](#screenshots) · [Build from source](#build-from-source) · [All releases](https://github.com/elorm-ye/Cutout-Studio/releases)

</div>

# Cutout Studio

Product photography made simple. Remove backgrounds from your shop photos, build a ready-to-post sales design, and keep your editable projects on your own device.

**No subscription, account, internet connection or model download is required for editing.** Optional app update checks use GitHub. The AI model and fonts ship with the app. Android 10 or newer is required.

## Download & install

1. Tap **[Get the Android APK](https://github.com/elorm-ye/Cutout-Studio/releases/latest/download/cutout-studio.apk)** above or open [the latest release](https://github.com/elorm-ye/Cutout-Studio/releases/latest).
2. On your Android phone, open the downloaded `cutout-studio.apk` file and follow Android's installation prompts. If asked, allow installs from your browser or file manager for this installation.
3. Open **Cutout Studio** and select photos from your gallery.

> **Updates:** New permanently signed APKs support Settings → App updates. Earlier preview builds may have incompatible temporary signatures. Do not uninstall or erase app data to upgrade (gallery exports cannot restore editable layers). Each APK release includes a SHA-256 checksum; see [release signing and migration](docs/ANDROID_RELEASES.md).

If no APK is listed yet, the first build may still be running. Check [GitHub Actions](https://github.com/elorm-ye/Cutout-Studio/actions/workflows/ci.yml).

## Features

| Create | Refine | Publish |
| --- | --- | --- |
| Batch background removal using on-device U²-NetP; add full-image overlays without AI | Restore or erase details with mask brushes; edits persist | Export transparent cutout PNGs or complete JPG/PNG posters |
| Editable fashion and product templates | Move, resize, rotate and adjust colour | Instagram posts, stories, WhatsApp Status and custom sizes |
| Automatic product layout | Add editable text, prices, backgrounds and textures | Save and reopen editable projects locally |

## See it in action

<p align="center">
<img src="docs/images/workflow.gif" width="864" alt="An editable sneaker sales poster being composed in Cutout Studio">
</p>

## Screenshots

| Assets | Canvas | Inspector |
| :---: | :---: | :---: |
| [![Imported sneaker and template gallery](docs/images/assets.png)](docs/images/assets.png) | [![Editable portrait poster with a sneaker, headline and GHC 250 price](docs/images/canvas.png)](docs/images/canvas.png) | [![Product position, transform and photo adjustment controls](docs/images/inspector.png)](docs/images/inspector.png) |
| Import photos and choose a template. | Compose the poster and edit its layers. | Refine position, colour and detail. |

### Wide-screen workspace

At **960 logical pixels** of available width, the product library and inspector appear alongside the artboard. Select any screenshot to inspect it at full resolution.

[![Wide editor with template previews, a selected sneaker on the central artboard and adjustment sliders on the right](docs/images/workspace.png)](docs/images/workspace.png)

The screenshots and GIF were captured from Flutter widgets using a sample cutout. The animation begins after background removal and shows the editing steps.

## Make a poster

1. **Import your photos.** Tap **Create New Poster** on Home, or tap a template to start with that design. Select one or more photos in the Android picker. For an offline session, choose files already stored on the phone.
2. **Check each cutout.** The checkerboard represents transparency. Select a product and open **Refine**. Use **Restore** to paint back missing details or **Erase** to remove unwanted areas. Adjust the foreground threshold for a broader correction. Applied brush edits and the threshold are retained when you reopen Refine or save the project. Reset clears these corrections.
3. **Choose the canvas.** Use the size menu above the artboard. New installations default to **4:5 Portrait**. Change the starting size in **Settings**, or enter a custom size for one project.
4. **Arrange the products.** Open **Assets** for templates or **Layout** for Balanced, Tall and Wide arrangements. Adjust margins and spacing before positioning individual products.
5. **Edit the offer.** Select a caption and open **Text** to change the wording, font, size, tracking, alignment or colour. Add separate text layers for prices, sizes, contact information or a shop name.
6. **Add overlays.** Tap **Overlay** on the editor toolbar (or **Add overlay** in Assets) and select a photo, logo or graphic. The complete image and existing PNG transparency stay intact (large images are resized to a maximum 2048 px long edge). Drag, resize, rotate or reorder it in **Layers**; product auto-layout will not move overlays.
7. **Save your work.** Tap the save icon, enter a project name and confirm. Reopen it from **My Projects**. Saving keeps the layers editable; exporting creates a separate image.
8. **Preview and export.** Use the eye icon to review the design without editing controls. Open **Export** and choose a format. Android saves the image in **Pictures/Cutout Studio**.

> **Editing order matters.** Refinement rebuilds the cutout from the original photo, so refine before applying colour adjustments. Changing templates replaces template captions. Add text you want to keep across templates as separate layers.

### Editor controls

| Task | How to do it |
| --- | --- |
| Move, resize or rotate | Drag a layer to move it. Use a two-finger gesture for scale and rotation, or open **Transform**. Guides appear near the centre. |
| Set a precise position | Select a layer, open **Inspector** and edit **Position X** or **Position Y**. |
| Select an obscured product | Open **Layers**, choose the product and use the arrow controls to change its stacking order. |
| Duplicate, centre or remove a layer | Select it and use the contextual toolbar under the canvas. |
| Zoom and pan | Tap **×** to clear selection. Use the hand control, zoom buttons and fit icon to navigate the canvas. |
| Change the background | Choose transparency or a colour preset, then select Solid, Paper, Grid or Frame. The workspace grid toggle is separate from the exported Grid texture. |
| Adjust a photo | Select a product. Change brightness, contrast, sharpness, exposure, saturation, white balance or shadows, then tap **Apply adjustments**. |
| Undo or redo | Use the header arrows. The editor holds up to 50 undo states during the current editing session. |

On a phone, swipe the bottom tool strip horizontally to reveal more controls. **Assets**, **Canvas** and **Inspector** switch between the main panels.

### Templates

| Collection | Templates | Suggested use |
| --- | --- | --- |
| Catalogue | Minimal Beige, Luxury Grey, Clean White | Single-product listings and price cards |
| Apparel | Fashion Pre-Order, Fashion Collage, Clothing Promo | Pre-orders, coordinated outfits and multi-product offers |
| Editorial | Watch Collection, Streetwear | Collection launches and limited releases |

To recreate the preview, choose **4:5 Portrait**, import a single product and select **Streetwear**. The *After Hours* headline, pre-order details and `GHC 250` price are editable text layers.

### Canvas sizes and export formats

| Preset | Width × height |
| --- | --- |
| 4:5 Portrait | 800 × 1000 px |
| Instagram Post / Square Ad | 1080 × 1080 px |
| Instagram Story / WhatsApp Status | 1080 × 1920 px |
| Custom | 256–4096 px per side, up to 12 megapixels. Enter, for example, `1200 x 1500`. |

- **PNG** exports the poster at its canvas dimensions and preserves transparent areas.
- **JPG** exports the poster with a white backing wherever the canvas is transparent.
- **Cutout PNG** appears when a product is selected. It saves the cropped product image with transparency, without the poster background or text.
- **Overlay PNG** exports the selected full-image overlay without the poster.

## Build from source

The downloadable build is produced by GitHub Actions. To develop locally, use the commands below. APKs are excluded from Git.

### Prerequisites

| Component | Tested configuration |
| --- | --- |
| Flutter / Dart | Flutter 3.50.4 stable, Dart 3.14.4 (CI); minimum Dart 3.13.1 |
| Java | JDK 21 for CI (Java 17 bytecode target) |
| Android toolchain | Android SDK 36, NDK 28.2.13676358, command-line tools and platform-tools |
| Target device | Android 10 (API 29) or newer, or an Android emulator |

Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) and [Android development tools](https://docs.flutter.dev/platform-integration/android/setup). Run `flutter doctor -v` and resolve any Android toolchain issues.

### Build a universal APK

```sh
git clone https://github.com/elorm-ye/Cutout-Studio.git
cd Cutout-Studio
flutter pub get
flutter build apk --debug
```

The resulting file is `build/app/outputs/flutter-apk/app-debug.apk`. Copy it to the phone and open it with Android's package installer, or enable USB debugging on a test device and run:

```sh
adb devices
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Launch **Cutout Studio** from the app drawer. No model download or API key is needed.

### Build smaller, architecture-specific APKs

```sh
flutter build apk --debug --split-per-abi
adb shell getprop ro.product.cpu.abi
```

Match the device ABI to the file in `build/app/outputs/flutter-apk/`:

| Device ABI | APK |
| --- | --- |
| `arm64-v8a` | `app-arm64-v8a-debug.apk` |
| `armeabi-v7a` | `app-armeabi-v7a-debug.apk` |
| `x86_64` | `app-x86_64-debug.apk` |

For example, on a 64-bit ARM phone:

```sh
adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-debug.apk
```

For maintainers, see [Android releases and signing](docs/ANDROID_RELEASES.md). Keep production signing credentials out of version control.

## Privacy and storage

| Data | Where it goes |
| --- | --- |
| Selected photos | The Android picker provides access to files the user selects. The app keeps private source copies for refinement. |
| Masks and cutouts | The app caches masks and stores transparent PNGs locally. Identical source content can reuse previous processing results. |
| Editable projects | JSON files in the app's documents directory reference local image files and store canvas, text and layer settings. |
| Exported images | Android MediaStore writes PNG and JPG files to the shared `Pictures/Cutout Studio` folder. |

The app does not require camera access, broad storage permissions, an account or a remote inference service. Android backup is disabled in the [manifest](android/app/src/main/AndroidManifest.xml).

**Deleting a project removes its layout.** Shared originals and cutouts can remain in app storage. Clearing app data or uninstalling removes private projects and assets. Gallery exports remain, but a flattened export cannot restore editable layers. Export important work before clearing storage.

## How background removal works

1. Android decodes the source, limiting the long edge to **2048 pixels** to control memory use. A single worker processes batch items in sequence.
2. The app prepares a **320 × 320** RGB input for the bundled [U²-NetP model](android/app/src/main/assets/u2netp.onnx). ONNX Runtime performs inference on the device CPU.
3. The predicted foreground mask is scaled back to the working image. The app applies the threshold and brush corrections, preserves the source colour channels and crops the result to the visible subject.
4. The layout engine uses the cropped dimensions to fit each product into its cell. Flutter renders the layers for both preview and export. Guides, selection outlines and the transparency checkerboard stay outside the exported image.

### Getting cleaner cutouts

U²-NetP detects prominent foreground objects. It may keep a person wearing a shirt or group several nearby items together. Thin straps, reflective jewellery and low-contrast edges can disappear.

- Photograph one product at a time, with space around its outline and a contrasting background.
- For a garment alone, use a flat lay or hanger photo. For a collection, import separate photos as a batch.
- Lower the foreground threshold to recover faint details. Raise it to remove more background. Use a small brush for final edge corrections.
- A larger export canvas cannot recover source detail lost during decoding or segmentation.

## Developer guide

| Source | Responsibility |
| --- | --- |
| [`lib/main.dart`](lib/main.dart) | App startup, gallery selection, batch progress, navigation and project library |
| [`lib/studio.dart`](lib/studio.dart) | Theme, template thumbnails, responsive panels and adjustment controls |
| [`lib/editor.dart`](lib/editor.dart) | Layout calculations, canvas gestures, rendering, history and export |
| [`lib/tools.dart`](lib/tools.dart) | Template application, refinement brushes, text and canvas tools |
| [`lib/models/`](lib/models/) and [`lib/services/project_storage.dart`](lib/services/project_storage.dart) | Layer data, project serialization and local storage |
| [`lib/utils/constants.dart`](lib/utils/constants.dart) | Template definitions, colours and canvas presets |
| [`MainActivity.kt`](android/app/src/main/kotlin/com/cutoutstudio/cutout_studio/MainActivity.kt) | Native image decoding, ONNX inference, adjustments, caching and MediaStore |
| [`test/`](test/) and [`tool/`](tool/) | Flutter tests and optional desktop model checks |

Flutter communicates with Android through the `studio` method channel. The native operations are `cut`, `adjust` and `save`. The package ID is `com.cutoutstudio.cutout_studio`.

### Automated checks

```sh
flutter pub get
dart analyze
flutter test --no-pub --coverage
```

The Flutter suite covers offline packaging, phone and wide-screen navigation, layout bounds, project persistence, layer editing, refinement controls and undo/redo. The coverage report is `coverage/lcov.info`. Widget tests use platform-channel fixtures; run the Android checks below to exercise native inference and gallery writes.

### Optional desktop model check

From the repository root, use a Python virtual environment with Pillow, NumPy and ONNX Runtime:

```sh
python -m pip install pillow numpy onnxruntime
python tool/check_model.py path/to/shoe.jpg path/to/watch.jpg
```

The script runs the bundled model and writes a `.cut.png` beside each input. These Python packages are only for the desktop check.

### Airplane-mode verification

- [ ] Install the APK, enable airplane mode and turn off Wi-Fi before opening the app.
- [ ] Import several local photos, including a low-resolution image and one with a busy background.
- [ ] Check the cutouts against light and dark backgrounds. Erase a small area and restore it.
- [ ] Apply a template, edit a price, move a product, then undo and redo the move.
- [ ] Save, force-stop the app and reopen the project from **My Projects**.
- [ ] Export PNG, JPG and a selected cutout. Check the gallery, transparency and poster dimensions.

The core workflow was exercised on an Android 11 x86_64 emulator with airplane mode enabled. The test batch included a handbag, watches, a worn shirt and a sneaker. The saved project reopened after a restart, and both poster formats and a transparent sneaker PNG exported successfully. Physical-phone performance and maximum reliable batch size remain unverified.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| The picker cannot open a photo offline | Download the original to local storage before starting an offline session. A cloud-provider thumbnail may still appear in the picker. |
| A tool or **Cutout PNG** is missing | Select a product layer. On phones, swipe the tool strip or open **Inspector**. Text layers have different controls. |
| A project looks different after switching templates | Template changes replace sample captions and rearrange products. Use Undo to return to the previous layout. |
| A custom size is rejected | Enter two whole numbers separated by `x`. Check both side limits and the total pixel count. |
| Installation reports an ABI mismatch | Use the universal APK or check the phone's ABI using the command above. |
| Flutter cannot connect to the Dart VM service | Debug builds also omit `INTERNET`. The VM service cannot open its local socket. Install with `adb install -r`, open the app manually and use `adb logcat` for diagnostics. |

## Credits and feedback

- **Segmentation:** [U²-Net](https://github.com/xuebinqin/U-2-Net) by Qin et al.; [U²-NetP ONNX weights](https://github.com/danielgatis/rembg/releases/download/v0.0.0/u2netp.onnx) distributed through rembg; [ONNX Runtime](https://onnxruntime.ai/).
- **Interface:** [Offline Poster Maker in Figma Make](https://www.figma.com/make/HmUtZo36bGnM2XrZVdZLID/Offline-Poster-Maker), [shadcn/ui](https://github.com/shadcn-ui/ui) and the [Flutter shadcn_ui package](https://pub.dev/packages/shadcn_ui).
- **Typography:** Inter, Playfair Display and Anton. Bundled third-party license notices are in [`assets/`](assets/).
- **Preview photography:** [Red sneaker sample on Unsplash](https://images.unsplash.com/photo-1542291026-7eec264c27ff). The product photo is used in documentation only.

To [report an issue](https://github.com/elorm-ye/Cutout-Studio/issues/new), include the Android version, device model, input dimensions, steps to reproduce and expected result. Use a non-sensitive sample photo if an image is needed.
