import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/adblock_config.dart';
import '../service/deep_link_handler.dart';

class YoutubeScreen extends StatefulWidget {
  const YoutubeScreen({super.key});

  @override
  State<YoutubeScreen> createState() => _YoutubeScreenState();
}

class _YoutubeScreenState extends State<YoutubeScreen> with WidgetsBindingObserver {
  InAppWebViewController? webViewController;
  double progress = 0;
  bool canGoBack = false;
  bool canGoForward = false;
  bool isInBackground = false;
  
  static const String youtubeUrl = 'https://www.youtube.com';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    DeepLinkHandler.init(() => webViewController);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    DeepLinkHandler.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      isInBackground = state == AppLifecycleState.paused || 
                       state == AppLifecycleState.inactive ||
                       state == AppLifecycleState.detached;
    });
    
    if (webViewController != null) {
      if (isInBackground) {
        // Switch to audio-only or lower quality when in background
        webViewController!.evaluateJavascript(source: '''
          (function() {
            const video = document.querySelector('video');
            if (video) {
              // Try to use audio-only if available
              video.pause();
              // Lower quality
              const qualityButton = document.querySelector('.ytp-settings-button');
              // Force lower resolution
              video.style.display = 'none';
              // Keep playing audio
              video.play().catch(()=>{});
            }
            // Hide video element to save resources
            const player = document.querySelector('#movie_player');
            if (player) {
              player.style.opacity = '0.01';
            }
          })();
        ''');
      } else {
        // Restore video when in foreground
        webViewController!.evaluateJavascript(source: '''
          (function() {
            const video = document.querySelector('video');
            if (video) {
              video.style.display = '';
            }
            const player = document.querySelector('#movie_player');
            if (player) {
              player.style.opacity = '1';
            }
          })();
        ''');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            if (progress < 1.0)
              LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey[900],
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.red),
              ),
            Expanded(
              child: InAppWebView(
                initialUrlRequest: URLRequest(url: WebUri(youtubeUrl)),
                initialSettings: InAppWebViewSettings(
                  javaScriptEnabled: true,
                  domStorageEnabled: true,
                  databaseEnabled: true,
                  mediaPlaybackRequiresUserGesture: false,
                  allowsInlineMediaPlayback: true,
                  useHybridComposition: true,
                  supportZoom: false,
                  builtInZoomControls: false,
                  displayZoomControls: false,
                  verticalScrollBarEnabled: false,
                  horizontalScrollBarEnabled: false,
                  cacheEnabled: true,
                  thirdPartyCookiesEnabled: true,
                ),
                onWebViewCreated: (controller) {
                  webViewController = controller;
                },
                onLoadStart: (controller, url) {
                  setState(() {
                    progress = 0;
                  });
                },
                onProgressChanged: (controller, progressValue) {
                  setState(() {
                    progress = progressValue / 100;
                  });
                },
                onUpdateVisitedHistory: (controller, url, androidIsReload) async {
                  setState(() async {
                    canGoBack = await controller.canGoBack();
                    canGoForward = await controller.canGoForward();
                  });
                },
                shouldOverrideUrlLoading: (controller, navigationAction) async {
                  final uri = navigationAction.request.url;
                  if (uri == null) return NavigationActionPolicy.CANCEL;
                  
                  final host = uri.host;
                  // Allow only YouTube domains
                  if (host.contains('youtube.com') || 
                      host.contains('youtu.be') || 
                      host.contains('google.com') && uri.toString().contains('youtube') ||
                      host.contains('accounts.google.com') ||
                      host.contains('gstatic.com')) {
                    return NavigationActionPolicy.ALLOW;
                  }
                  
                  // Open external links in default browser if somehow needed
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                  return NavigationActionPolicy.CANCEL;
                },
                onLoadStop: (controller, url) async {
                  setState(() {
                    progress = 1.0;
                  });
                  
                  // Inject adblock script
                  await controller.evaluateJavascript(source: AdBlockConfig.adBlockScript);
                },
                onConsoleMessage: (controller, consoleMessage) {
                  // Debug console if needed
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        color: Colors.black,
        height: 56,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: canGoBack
                  ? () async {
                      if (await webViewController?.canGoBack() ?? false) {
                        webViewController?.goBack();
                      }
                    }
                  : null,
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward, color: Colors.white),
              onPressed: canGoForward
                  ? () async {
                      if (await webViewController?.canGoForward() ?? false) {
                        webViewController?.goForward();
                      }
                    }
                  : null,
            ),
            IconButton(
              icon: const Icon(Icons.home, color: Colors.white),
              onPressed: () {
                webViewController?.loadUrl(
                  urlRequest: URLRequest(url: WebUri(youtubeUrl)),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: () {
                webViewController?.reload();
              },
            ),
          ],
        ),
      ),
    );
  }
}
