import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';

import '../config/adblock_config.dart';
import '../config/youtube_media_session_config.dart';
import '../config/youtube_url_policy.dart';
import '../config/youtube_theme_config.dart';
import '../service/deep_link_handler.dart';

class YoutubeScreen extends StatefulWidget {
  const YoutubeScreen({super.key, required this.onThemeChanged});

  final ValueChanged<bool> onThemeChanged;

  @override
  State<YoutubeScreen> createState() => _YoutubeScreenState();
}

class _YoutubeScreenState extends State<YoutubeScreen>
    with WidgetsBindingObserver {
  InAppWebViewController? _webViewController;
  double progress = 0;

  static const String youtubeUrl = 'https://www.youtube.com';

  late String _themeChangeScript;
  late String _remotePlayScript;
  late String _adBlockScript;

  bool _scriptLoaded = false;
  bool _scriptLoading = true;

  Future<void> _initScripts() async {
    if (_scriptLoaded) return;
    try {
      _scriptLoaded = false;
      if (!_scriptLoading) {
        _scriptLoading = true;
        if (mounted) {
          setState(() {});
        }
      }
      await Future.wait([
        YouTubeThemeConfig.themeChangeScript.then((script) {
          _themeChangeScript = script;
        }),
        YouTubeMediaSessionConfig.remotePlayScript.then((script) {
          _remotePlayScript = script;
        }),
        AdBlockConfig.adBlockScript.then((script) {
          _adBlockScript = script;
        }),
      ]);
      _logWebViewDebug('[YouTubeWebView] Scripts loaded successfully.');
      _scriptLoaded = true;
    } catch (e) {
      _logWebViewDebug('[YouTubeWebView] Failed to load scripts: $e');
    } finally {
      _scriptLoading = false;
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    DeepLinkHandler.init(() => _webViewController);
    _initScripts();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    DeepLinkHandler.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;

    final source = switch (state) {
      AppLifecycleState.inactive =>
        YouTubeMediaSessionConfig.appPreparingBackgroundScript,
      AppLifecycleState.hidden || AppLifecycleState.paused =>
        YouTubeMediaSessionConfig.appBackgroundedScript,
      AppLifecycleState.resumed => YouTubeMediaSessionConfig.appResumedScript,
      _ => null,
    };
    if (source != null) unawaited(_evaluateLifecycleScript(source));
  }

  Future<void> _evaluateLifecycleScript(String source) async {
    final controller = _webViewController;
    if (controller == null) return;

    try {
      await controller.evaluateJavascript(source: source);
    } catch (error) {
      _logWebViewDebug('[YouTubeRemotePlay] Lifecycle script failed: $error');
    }
  }

  void _updateProgress(double value) {
    if (!mounted) return;
    setState(() => progress = value.clamp(0, 1).toDouble());
  }

  void _logWebViewDebug(String message) {
    if (kDebugMode) debugPrint(message);
  }

  SystemUiOverlayStyle _systemUiOverlayStyleFor(bool isDarkTheme) {
    return SystemUiOverlayStyle(
      statusBarColor: isDarkTheme ? const Color(0xFF0F0F0F) : Colors.white,
      statusBarIconBrightness: isDarkTheme ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDarkTheme ? Brightness.dark : Brightness.light,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = Theme.brightnessOf(context) == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _systemUiOverlayStyleFor(isDarkTheme),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (progress < 1.0)
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).colorScheme.primary,
                  ),
                ),
              Expanded(
                child: InAppWebView(
                  initialUrlRequest: URLRequest(url: WebUri(youtubeUrl)),
                  initialUserScripts: UnmodifiableListView<UserScript>([
                    UserScript(
                      source: _themeChangeScript,
                      injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
                    ),
                    UserScript(
                      source: _remotePlayScript,
                      injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
                    ),
                  ]),
                  initialSettings: InAppWebViewSettings(
                    javaScriptEnabled: true,
                    domStorageEnabled: true,
                    databaseEnabled: true,
                    mediaPlaybackRequiresUserGesture: false,
                    allowsInlineMediaPlayback: true,
                    allowsPictureInPictureMediaPlayback: true,
                    useHybridComposition: true,
                    supportZoom: false,
                    builtInZoomControls: false,
                    displayZoomControls: false,
                    disableLongPressContextMenuOnLinks: true,
                    useShouldOverrideUrlLoading: true,
                    supportMultipleWindows: false,
                    verticalScrollBarEnabled: false,
                    horizontalScrollBarEnabled: false,
                    cacheEnabled: true,
                    thirdPartyCookiesEnabled: true,
                  ),
                  onWebViewCreated: (controller) {
                    _webViewController = controller;
                    _logWebViewDebug(
                      '[YouTubeWebView] Controller created on '
                      '${defaultTargetPlatform.name}.',
                    );
                    if (defaultTargetPlatform == TargetPlatform.iOS &&
                        kDebugMode) {
                      controller.addJavaScriptHandler(
                        handlerName:
                            YouTubeMediaSessionConfig.diagnosticHandlerName,
                        callback: (arguments) {
                          if (arguments.isNotEmpty) {
                            _logWebViewDebug(arguments.first.toString());
                          }
                          return null;
                        },
                      );
                    }
                    controller.addJavaScriptHandler(
                      handlerName: YouTubeThemeConfig.handlerName,
                      callback: (arguments) {
                        if (arguments.isNotEmpty) {
                          final theme = arguments.first;
                          if (theme == 'dark') {
                            _logWebViewDebug(
                              '[YouTubeTheme] WebView reported dark theme.',
                            );
                            widget.onThemeChanged(true);
                            SystemChrome.setSystemUIOverlayStyle(
                              _systemUiOverlayStyleFor(true),
                            );
                          } else if (theme == 'light') {
                            _logWebViewDebug(
                              '[YouTubeTheme] WebView reported light theme.',
                            );
                            widget.onThemeChanged(false);
                            SystemChrome.setSystemUIOverlayStyle(
                              _systemUiOverlayStyleFor(false),
                            );
                          }
                        }
                        return null;
                      },
                    );
                    DeepLinkHandler.onControllerReady(controller);
                  },
                  onLoadStart: (controller, url) {
                    _logWebViewDebug(
                      '[YouTubeWebView] Loading ${url?.host ?? 'unknown host'}',
                    );
                    _updateProgress(0);
                  },
                  onProgressChanged: (controller, progressValue) {
                    _updateProgress(progressValue / 100);
                  },
                  shouldOverrideUrlLoading: (controller, navigationAction) async {
                    final uri = navigationAction.request.url;
                    if (uri == null) return NavigationActionPolicy.CANCEL;
                    if (uri.scheme != 'http' && uri.scheme != 'https') {
                      return NavigationActionPolicy.CANCEL;
                    }

                    if (!navigationAction.isForMainFrame) {
                      return NavigationActionPolicy.ALLOW;
                    }

                    if (YoutubeUrlPolicy.isAllowedInWebView(uri)) {
                      return NavigationActionPolicy.ALLOW;
                    }

                    _logWebViewDebug(
                      '[YouTubeWebView] Blocked top-level navigation to '
                      '${uri.scheme}://${uri.host} '
                      '(redirect: ${navigationAction.isRedirect ?? false}).',
                    );

                    return NavigationActionPolicy.CANCEL;
                  },
                  onLoadStop: (controller, url) async {
                    _logWebViewDebug(
                      '[YouTubeWebView] Loaded ${url?.host ?? 'unknown host'}',
                    );
                    _updateProgress(1);

                    // Inject adblock script
                    await controller.evaluateJavascript(source: _adBlockScript);
                    await controller.evaluateJavascript(
                      source: _themeChangeScript,
                    );
                  },
                  onReceivedError: (controller, request, error) {
                    _logWebViewDebug(
                      '[YouTubeWebView] Load error at '
                      '${request.url.host}: '
                      '${error.description}',
                    );
                  },
                  onLoadResource: (controller, resource) {
                    debugPrint('[RESOURCE] ${resource.url}');
                  },
                  shouldInterceptRequest: (controller, request) async {
                    debugPrint(
                      '[INTERCEPT REQ] ${request.url} (${request.method})',
                    );
                    return null;
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
