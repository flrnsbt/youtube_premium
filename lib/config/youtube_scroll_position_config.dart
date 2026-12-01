import 'package:flutter/services.dart';

class YoutubeScrollPositionConfig {
  static const String handlerName = 'youtubeScrollPositionChanged';
  static const String scrollPositionScriptFile =
      'lib/config/js/youtube_scroll_position_script.js';
  static Future<String> get scrollPositionScript =>
      _scrollPositionScript ??= _loadScrollPositionScript();

  static Future<String>? _scrollPositionScript;

  static Future<String> _loadScrollPositionScript() {
    return rootBundle.loadString(scrollPositionScriptFile);
  }
}
