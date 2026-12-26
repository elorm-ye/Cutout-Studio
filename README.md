# Cutout Studio

Offline AI-powered product poster maker for Android.

Cutout Studio lets fashion retailers, clothing vendors, watch sellers, shoe vendors and
online businesses select ordinary product photographs from their gallery and automatically
transform them into clean, professional product cutouts arranged into beautiful promotional
posters.

## Features

- **Offline AI background removal** – on-device segmentation, no internet required
- **Cutout workspace** – move, resize, rotate, duplicate, delete and layer products
- **Poster templates** – minimal, luxury, white-background, fashion, watch, streetwear and more
- **Automatic layout** – intelligent arrangement of multiple products
- **Text editing** – fonts, sizes, colours, alignment; fully editable until export
- **Image enhancement** – brightness, contrast, sharpness, exposure, saturation, white balance
- **Export** – PNG and JPG with preset canvas sizes (Instagram, WhatsApp, square, custom)
- **Local project saving** – all projects and images stay on the device
- **Android permissions** – gallery read/write, camera

## Getting Started

```bash
flutter pub get
flutter run
```

## Build a debug APK

```bash
flutter build apk --debug
```

The output APK is at `build/app/outputs/flutter-apk/app-debug.apk`.

## Requirements

- Flutter 3.x
- Android SDK (API 21+)
- Works completely offline after installation; all AI models are bundled in the app
