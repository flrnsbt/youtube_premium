# YouTube Premium

A Flutter app that displays YouTube's mobile website in an embedded browser, with
basic browser navigation and YouTube app-scheme deep links.

## Behavior and limitations

- Links to supported YouTube and Google domains stay in the app; other web links
  open in the device browser.
- Page-level ad filtering is best-effort and can break when YouTube changes its
  website.
- On iOS, if a video was playing as the app leaves the foreground, the app
  makes a best-effort play retry if backgrounding pauses it. YouTube or WebKit
  may reject the retry, so background playback is not guaranteed.
- Google sign-in may be unavailable in an embedded browser; authentication is
  controlled by Google.
- This app is not affiliated with YouTube or Google.

## Development

```sh
flutter pub get
flutter run
flutter analyze
flutter test
```

The iOS target declares the `audio` background mode and configures a playback
audio session. Validate background playback on a real iOS device; an iOS build
also requires Xcode and CocoaPods.
