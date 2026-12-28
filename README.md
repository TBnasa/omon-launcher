# Omon Launcher

A minimalist, free, ad-free, and open-source (MIT) Android launcher with a sharp-edged monochrome brutalist aesthetic.

Built with Flutter and a direct native Android Kotlin `MethodChannel` bridge — zero trackers, zero ads, and zero third-party pub packages.

## Features

- **Sharp-Edged Brutalist Design:** Strict `0px` corner geometry, crisp hairline borders, high-contrast pure black-and-white Dark & Light themes, and distraction-free typography.
- **Pure `#000000` Default Canvas & Wallpaper Mode:** Defaults to a full-bleed pure `#000000` solid black canvas (or `#FFFFFF` in light mode) behind system bars, with an optional live wallpaper mode featuring configurable dimming (`0%–85%`) and automatic contrast adaptation.
- **Built-In Pixel-Art Icon Engine:** Native Kotlin icon rasterizer that renders full-bleed nearest-neighbor square pixel-art icons with clean solid fills (no noisy checkerboard dithering on flat backgrounds), three live-switchable styles (**Pixel B&W**, **Pixel Color**, and **Original**), and configurable pixel density (**16px**, **20px**, or **24px** grid) across the home dock and app drawer.
- **Zero-Jank App Drawer:** GPU-composited slide-up drawer supporting both **Grid** (3–5 columns) and **Minimal List** layouts, **A–Z / Most Used / Newest** sorting, live app count header, an interactive **A–Z** quick-index rail, frequent/recent apps row, and instant **English & Turkish** character-aware search (matching custom app names too).
- **Rich Layout, Customization & Gesture Settings:** Configure At-a-Glance header (24h/12h clock, date, live battery percentage), optional **RAM/ROM system telemetry** strip, optional **editable focus note** on home, **custom app renaming**, **dock/home reordering**, search bar, dock visibility and slot count (4–5), compact/medium/large icon presets, hidden apps, **JSON backup/restore via clipboard**, and double-tap / swipe-down gestures (notifications, search, settings, or none).
- **Bilingual Localization:** Ships with **English** as the default language and full **Turkish** localization switchable live in settings.
- **Zero Third-Party Pub Packages:** All native Android integration (installed app queries, icon loading, package launch/info/uninstall, wallpaper & notification shade access, battery status, and `SharedPreferences` persistence) runs directly through `MainActivity.kt` via a Kotlin `MethodChannel` bridge.

## Tech Stack

- **UI Framework:** Flutter (Dart SDK `^3.14.0`)
- **Native Bridge:** Android Kotlin (`MethodChannel`, `minSdk 26`, `targetSdk 35`, `compileSdk 36`)
- **Storage:** Native Android `SharedPreferences` (JSON-serialized immutable settings)

## Local Development & Build

### Prerequisites
- Flutter SDK (with Dart `^3.14.0`)
- Android SDK (API 35 / 36) & JDK 17

### Analyze & Test
```bash
flutter analyze
flutter test
```

### Build Release APK (ARM64, Stripped & Shrunk)
```bash
flutter build apk --release --target-platform android-arm64 --obfuscate --split-debug-info=build/debug-info --extra-gen-snapshot-options=--strip
```

The release APK is generated at `build/app/outputs/flutter-apk/app-release.apk` (~7.4 MB for ARM64). R8 shrinking, resource trimming, Dart symbol stripping, and compressed native libraries (`useLegacyPackaging = true`) minimize the APK download size.

## Privacy

Omon Launcher collects **zero telemetry**, includes **no analytics or ads**, and requests no internet permission for user tracking. All launcher settings and usage counts remain strictly on-device.

## License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.
