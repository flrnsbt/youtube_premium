import 'package:flutter/services.dart';

class YouTubeThemeConfig {
  static const String handlerName = 'youtubeThemeChanged';

  static const String themeChangeScriptFile =
      'lib/config/js/theme_change_script.js';
  static  Future<String> get themeChangeScript => _themeChangeScript ??= _loadThemeChangeScript();

  static Future<String>? _themeChangeScript;

  static Future<String> _loadThemeChangeScript() {
    return rootBundle.loadString(themeChangeScriptFile);
  }
}
