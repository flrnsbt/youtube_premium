import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class DeepLinkHandler {
  static final _appLinks = AppLinks();
  static StreamSubscription? _subscription;

  static void init(InAppWebViewController? Function() getController) {
    _subscription = _appLinks.uriLinkStream.listen((uri) {
      final controller = getController();
      if (controller != null && uri.host.contains('youtube')) {
        controller.loadUrl(urlRequest: URLRequest(url: WebUri(uri.toString())));
      }
    });
    
    // Handle initial link
    _appLinks.getInitialLink().then((uri) {
      if (uri != null && uri.host.contains('youtube')) {
        Future.delayed(const Duration(seconds: 1), () {
          final controller = getController();
          controller?.loadUrl(urlRequest: URLRequest(url: WebUri(uri.toString())));
        });
      }
    });
  }

  static void dispose() {
    _subscription?.cancel();
  }
}
