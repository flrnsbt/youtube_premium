import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class YouTubeMediaSessionConfig {
  static const String diagnosticHandlerName = 'youtubeRemotePlayDiagnostic';
  static const String appPreparingBackgroundScript =
      'window.__youtubeRemotePlayHandleAppLifecycle?.("preparingBackground");';
  static const String appBackgroundedScript =
      'window.__youtubeRemotePlayHandleAppLifecycle?.("background");';
  static const String appResumedScript =
      'window.__youtubeRemotePlayHandleAppLifecycle?.("resumed");';

  static const String iosRemotePlayScriptFile =
      'lib/config/js/ios_remote_play_script.js';
  static const String androidRemotePlayScriptFile =
      'lib/config/js/android_remote_play_script.js';

  static Future<String> get remotePlayScript =>
      _remotePlayScript ??= _loadRemotePlayScript();

  static Future<String>? _remotePlayScript;

  static Future<String> _loadRemotePlayScript() {
    final file = switch (defaultTargetPlatform) {
      TargetPlatform.iOS => iosRemotePlayScriptFile,
      TargetPlatform.android => androidRemotePlayScriptFile,
      _ => throw UnsupportedError(
        'Unsupported platform: $defaultTargetPlatform',
      ),
    };
    return rootBundle.loadString(file);
  }
}
