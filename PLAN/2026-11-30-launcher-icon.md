# 2026-11-30 — Launcher icon (tier S)

**Change**: replace the default Flutter launcher icon with the official logo `assets/logo-icon.png`.

- `flutter_launcher_icons` 0.14.4 (dev dependency); config block in `pubspec.yaml`.
- Regenerate with `dart run flutter_launcher_icons` after changing the logo.
- Android adaptive icon: the logo is the foreground, the background is `#000000` (`values/colors.xml`), with a 16% inset. The glyph ends up at about 42% of the 108dp layer, inside the 66dp safe circle for circle, squircle, rounded-square and teardrop masks. The logo's own black square blends into the black background, so no transparent copy was needed.
- Legacy `mipmap-*/ic_launcher.png` files are the full-bleed logo (fallback only; minSdk 29 always uses the adaptive icon).
- iOS is out of scope: the project is Android only and has no `ios/` directory. To support iOS later, run `flutter create --platforms=ios .`, set `ios: true` and regenerate.
- Splash screen, app label and application ID are unchanged.
