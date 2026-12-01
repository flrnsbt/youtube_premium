import 'package:flutter/services.dart';

class AdBlockConfig {
  static const String adBlockScriptFile = 'lib/config/js/adblock_script.js';
  static  Future<String> get adBlockScript => _adBlockScript ??= _loadAdBlockScript();
  static Future<String>? _adBlockScript;

  static Future<String> _loadAdBlockScript() {
    return rootBundle.loadString(adBlockScriptFile);
  }
}
