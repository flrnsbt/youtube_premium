import 'package:flutter/services.dart';

class YoutubeBackButtonConfig {
  static const String backButtonScriptFile =
      'lib/config/js/youtube_back_button_script.js';
  static Future<String> get backButtonScript =>
      _backButtonScript ??= _loadBackButtonScript();

  static Future<String>? _backButtonScript;

  static Future<String> _loadBackButtonScript() {
    return rootBundle.loadString(backButtonScriptFile);
  }
}
