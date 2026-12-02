# YouTube Premium

A Flutter client for YouTube's mobile website built around `flutter_inappwebview`, with client-side ad blocking, background audio & remote playback support, automatic theme synchronization, contextual navigation controls, and deep-link handling.

## Features

- **In-App YouTube WebView** ([youtube_screen.dart](lib/ui/youtube_screen.dart))
  - Loads `https://www.youtube.com` with JavaScript, DOM storage, third-party cookies, inline playback, and Picture-in-Picture enabled.
  - Includes a top linear loading progress indicator and native pull-to-refresh on Android and iOS.
- **Ad & Promo Blocking** ([adblock_script.js](lib/config/js/adblock_script.js))
  - Intercepts ad-related `fetch` and `XMLHttpRequest` calls.
  - Removes ad containers and "Open app" prompts from the DOM, clicks skip-ad buttons automatically, and mutes/speeds up active ad videos.
- **Background Audio & Media Session Support** ([main.dart](lib/main.dart), [youtube_media_session_config.dart](lib/config/youtube_media_session_config.dart), [ios_remote_play_script.js](lib/config/js/ios_remote_play_script.js))
  - Configures `audio_session` for music playback and enables the `audio` background mode on iOS ([Info.plist](ios/Runner/Info.plist)).
  - Hooks WebView lifecycle transitions (`inactive`, `hidden`/`paused`, `resumed`) and wraps the Media Session API on iOS to preserve playback and remote play/pause controls.
- **Dynamic Theme Sync** ([theme_change_script.js](lib/config/js/theme_change_script.js), [youtube_theme_config.dart](lib/config/youtube_theme_config.dart))
  - Observes YouTube's active light/dark theme in the WebView and updates the Flutter Material 3 theme and system status bar styling to match.
- **Contextual Navigation Overlay** ([youtube_navigation_state.dart](lib/config/youtube_navigation_state.dart), [youtube_back_button_script.js](lib/config/js/youtube_back_button_script.js), [youtube_scroll_position_script.js](lib/config/js/youtube_scroll_position_script.js))
  - Hides YouTube's top-bar logo on non-home pages and displays floating **Back** and **Home** pill buttons on detail pages (`/watch`, `/shorts/...`, `/live/...`, `/clip/...`, `/channel/...`, `/@handle`, `/playlist`).
- **Deep Linking & URL Policy** ([deep_link_handler.dart](lib/service/deep_link_handler.dart), [youtube_url_policy.dart](lib/config/youtube_url_policy.dart))
  - Supports `https://` links for `youtube.com`, `www.youtube.com`, `m.youtube.com`, and `youtu.be`, as well as the custom `youtubepremium://` scheme (e.g., `youtubepremium://watch?v=...`).
  - Restricts top-level WebView navigation to YouTube domains (`youtube.com`, `youtube-nocookie.com`, `youtu.be`) and Google sign-in/consent hosts (`accounts.google.*`, `consent.google.*`).

## Project Structure

```text
lib/
├── main.dart                                  # App entry point, AudioSession setup, Material 3 theme
├── config/
│   ├── adblock_config.dart                    # Ad-block script loader
│   ├── youtube_back_button_config.dart        # Top-bar logo hiding script loader
│   ├── youtube_media_session_config.dart      # Platform-specific remote play config & lifecycle hooks
│   ├── youtube_navigation_state.dart          # Route stack & floating Back/Home button visibility logic
│   ├── youtube_scroll_position_config.dart    # Scroll position bridge config
│   ├── youtube_theme_config.dart              # Theme sync bridge config
│   ├── youtube_url_policy.dart                # WebView URL allowlist & deep-link normalizer
│   └── js/                                    # Injected WebView JavaScript assets
├── service/
│   └── deep_link_handler.dart                 # app_links listener & initial/pending link routing
└── ui/
    └── youtube_screen.dart                    # Main WebView screen, JS handlers, and navigation overlay
scripts/
└── with_platform_assets.sh                    # Temporarily excludes unused platform JS assets during builds
test/
├── youtube_navigation_state_test.dart
└── youtube_url_policy_test.dart
```

## Prerequisites

- **Flutter**: `stable` (pinned in [.fvmrc](.fvmrc)); [FVM](https://fvm.app/) is supported and automatically resolved by the [Makefile](Makefile).
- **Dart SDK**: `^3.13.7` (see [pubspec.yaml](pubspec.yaml)).
- **Android builds**: Android SDK & Java 17 (`keytool` for generating release signing keys).
- **iOS builds**: macOS with Xcode and CocoaPods.
- **GitHub releases** (optional): GitHub CLI (`gh`) for `make release`.
- **Environment file**: `.env` in the repository root (passed via `--dart-define-from-file=.env` in `Makefile` commands; an empty `.env` file works if no custom defines are needed).

## Getting Started

1. **Install dependencies** (and sync the FVM Flutter SDK if using FVM):

   ```sh
   make pub_get
   ```

   Or directly with Flutter:

   ```sh
   flutter pub get
   ```

2. **Run the app**:

   ```sh
   # Android (defaults to emulator-5554 in Makefile)
   make run-android

   # iOS (set IOS_DEVICE_ID to your target device/simulator ID)
   make run-ios-debug IOS_DEVICE_ID=<device-id>
   make run-ios-release IOS_DEVICE_ID=<device-id>
   ```

## Building & Packaging

The [Makefile](Makefile) wraps release builds with [with_platform_assets.sh](scripts/with_platform_assets.sh) so platform-specific JS scripts (`ios_remote_play_script.js` / `android_remote_play_script.js`) are excluded from the opposite platform's bundle.

Run `make help` to list the documented targets, or use:

- **Android release APKs** (split per ABI `armeabi-v7a`, `arm64-v8a`, `x86_64`, plus universal APK):
  ```sh
  make build-apk
  make package-android   # Copies APKs to dist/
  ```
- **Android release signing key** (generates `android/app/upload-keystore.jks` and `android/key.properties`):
  ```sh
  make android-release-key STORE_PASSWORD=<password>
  ```
- **iOS release build & IPA**:
  ```sh
  make build-ios
  make package-ios       # Copies .app and .ipa to dist/
  ```
- **Build all & publish GitHub release**:
  ```sh
  make package-dist
  make release
  ```

## Testing

Run the unit tests for navigation state and URL policy:

```sh
flutter test
# or with FVM:
fvm flutter test
```
