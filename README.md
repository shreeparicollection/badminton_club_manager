# Badminton Club Manager

Unified cross-platform Flutter repository supporting **Web (PWA)** and **Mobile (Android / iOS)**.

## Setup
```bash
flutter pub get
```

## Run as Web / PWA
```bash
flutter run -d chrome
```
Build production PWA bundle (`build/web`):
```bash
flutter build web --release
```

## Run as Mobile App (Later / Play Store & App Store)
```bash
flutter run
flutter build apk --release
```
Output APK location: `build/app/outputs/flutter-apk/app-release.apk`
