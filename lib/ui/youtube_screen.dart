import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/adblock_config.dart';
import '../config/youtube_back_button_config.dart';
import '../config/youtube_media_session_config.dart';
import '../config/youtube_navigation_state.dart';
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
  PullToRefreshController? _pullToRefreshController;
  double progress = 0;
  final YoutubeNavigationState _navigationState = YoutubeNavigationState();

  static const String youtubeUrl = 'https://www.youtube.com';

  String _themeChangeScript = '';
  String _backButtonScript = '';
  String _remotePlayScript = '';
  String _adBlockScript = '';

  bool _scriptLoaded = false;
  bool _scriptLoading = true;
  bool _scriptLoadFailed = false;

  Future<void> _initScripts({bool retry = false}) async {
    if (_scriptLoaded) return;
    if (retry) {
      _scriptLoading = true;
      _scriptLoadFailed = false;
      if (mounted) {
        setState(() {});
      }
    }
    try {
      await Future.wait([
        YouTubeThemeConfig.themeChangeScript.then((script) {
          _themeChangeScript = script;
        }),
        YoutubeBackButtonConfig.backButtonScript.then((script) {
          _backButtonScript = script;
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
      _scriptLoadFailed = false;
    } catch (e) {
      _logWebViewDebug('[YouTubeWebView] Failed to load scripts: $e');
      _scriptLoadFailed = true;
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
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android) {
      _pullToRefreshController = PullToRefreshController(
        settings: PullToRefreshSettings(color: const Color(0xFFFF0033)),
        onRefresh: _onRefresh,
      );
    }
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

  Future<void> _updateNavigationState({WebUri? url}) async {
    final controller = _webViewController;
    if (controller == null) return;

    final currentUrl = url ?? await controller.getUrl();
    final routeChanged = _navigationState.observeUrl(
      currentUrl == null ? null : Uri.tryParse(currentUrl.toString()),
    );
    final canGoBack = await controller.canGoBack();
    if (!mounted || controller != _webViewController) {
      return;
    }
    if (routeChanged || _navigationState.canGoBack != canGoBack) {
      setState(() => _navigationState.updateCanGoBack(canGoBack));
    }
  }

  Future<void> _goBack() async {
    final controller = _webViewController;
    if (controller == null || !await controller.canGoBack()) return;

    await controller.goBack();
    await _updateNavigationState();
  }

  Future<void> _goHome() async {
    await _webViewController?.loadUrl(
      urlRequest: URLRequest(url: WebUri(youtubeUrl)),
    );
  }

  Future<void> _handleSystemBack() async {
    final controller = _webViewController;
    if (controller != null && await controller.canGoBack()) {
      await controller.goBack();
      await _updateNavigationState();
      return;
    }
    if (!mounted) return;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      await SystemNavigator.pop();
    }
  }

  Future<void> _openExternalUrl(Uri uri) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        _logWebViewDebug(
          '[YouTubeWebView] Could not launch external URL: '
          '${uri.scheme}://${uri.host}',
        );
      }
    } catch (error) {
      _logWebViewDebug(
        '[YouTubeWebView] Failed to launch external URL: $error',
      );
    }
  }

  Future<void> _onRefresh() async {
    final controller = _webViewController;
    if (controller == null) {
      await _endPullToRefresh();
      return;
    }

    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final url = await controller.getUrl();
        if (url != null) {
          await controller.loadUrl(urlRequest: URLRequest(url: url));
        } else {
          await controller.reload();
        }
      } else {
        await controller.reload();
      }
    } catch (error) {
      _logWebViewDebug('[YouTubeWebView] Refresh failed: $error');
      await _endPullToRefresh();
    }
  }

  Future<void> _endPullToRefresh() async {
    await _pullToRefreshController?.endRefreshing();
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_handleSystemBack());
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: _systemUiOverlayStyleFor(isDarkTheme),
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: _buildBody(context),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_scriptLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_scriptLoadFailed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Failed to initialize scripts.'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => _initScripts(retry: true),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final initialScripts = <UserScript>[
      if (_adBlockScript.isNotEmpty)
        UserScript(
          source: _adBlockScript,
          injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
        ),
      if (_themeChangeScript.isNotEmpty)
        UserScript(
          source: _themeChangeScript,
          injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
        ),
      if (_backButtonScript.isNotEmpty)
        UserScript(
          source: _backButtonScript,
          injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
        ),
      if (_remotePlayScript.isNotEmpty)
        UserScript(
          source: _remotePlayScript,
          injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
        ),
    ];

    final showNavigationOverlay =
        _navigationState.shouldShowBackButton ||
        _navigationState.shouldShowHomeButton;

    return Column(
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
          child: Stack(
            children: [
              InAppWebView(
                initialUrlRequest: URLRequest(url: WebUri(youtubeUrl)),
                initialUserScripts: UnmodifiableListView<UserScript>(
                  initialScripts,
                ),
                pullToRefreshController: _pullToRefreshController,
                initialSettings: InAppWebViewSettings(
                  javaScriptEnabled: true,
                  transparentBackground: true,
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
                    '[YouTubeWebView] Loading '
                    '${url?.host ?? 'unknown host'}',
                  );
                  _updateProgress(0);
                  unawaited(_updateNavigationState(url: url));
                },
                onProgressChanged: (controller, progressValue) {
                  _updateProgress(progressValue / 100);
                  if (progressValue == 100) {
                    unawaited(_endPullToRefresh());
                  }
                },
                shouldOverrideUrlLoading: (controller, navigationAction) async {
                  final uri = navigationAction.request.url;
                  if (uri == null) {
                    return NavigationActionPolicy.CANCEL;
                  }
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
                    '[YouTubeWebView] Opening external URL '
                    '${uri.scheme}://${uri.host} '
                    '(redirect: ${navigationAction.isRedirect ?? false}).',
                  );
                  unawaited(_openExternalUrl(uri));

                  return NavigationActionPolicy.CANCEL;
                },
                onUpdateVisitedHistory: (controller, url, isReload) {
                  unawaited(_updateNavigationState(url: url));
                },
                onLoadStop: (controller, url) async {
                  _logWebViewDebug(
                    '[YouTubeWebView] Loaded ${url?.host ?? 'unknown host'}',
                  );
                  _updateProgress(1);
                  await _updateNavigationState(url: url);
                  await _endPullToRefresh();

                  if (_adBlockScript.isNotEmpty) {
                    await controller.evaluateJavascript(
                      source: _adBlockScript,
                    );
                  }
                  if (_themeChangeScript.isNotEmpty) {
                    await controller.evaluateJavascript(
                      source: _themeChangeScript,
                    );
                  }
                  if (_backButtonScript.isNotEmpty) {
                    await controller.evaluateJavascript(
                      source: _backButtonScript,
                    );
                  }
                },
                onReceivedError: (controller, request, error) {
                  _logWebViewDebug(
                    '[YouTubeWebView] Load error at '
                    '${request.url.host}: '
                    '${error.description}',
                  );
                  unawaited(_endPullToRefresh());
                },
              ),
              if (showNavigationOverlay)
                Positioned(
                  top: 4,
                  left: 8,
                  child: Material(
                    color: Theme.of(context).colorScheme.surface
                        .withValues(alpha: 0.9),
                    shape: const StadiumBorder(),
                    elevation: 2,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_navigationState.shouldShowBackButton)
                          IconButton(
                            tooltip: 'Back',
                            onPressed: _goBack,
                            constraints: const BoxConstraints.tightFor(
                              width: 40,
                              height: 40,
                            ),
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.arrow_back),
                          ),
                        if (_navigationState.shouldShowHomeButton)
                          IconButton(
                            tooltip: 'Home',
                            onPressed: _goHome,
                            constraints: const BoxConstraints.tightFor(
                              width: 40,
                              height: 40,
                            ),
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.home),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
