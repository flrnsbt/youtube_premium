import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../config/youtube_url_policy.dart';

class DeepLinkHandler {
  static final _appLinks = AppLinks();
  static StreamSubscription<Uri>? _subscription;
  static Uri? _pendingLink;

  static void init(InAppWebViewController? Function() getController) {
    _subscription?.cancel();
    _pendingLink = null;
    _subscription = _appLinks.uriLinkStream.listen((uri) {
      _loadLink(uri, getController);
    });
    unawaited(_loadInitialLink(getController));
  }

  static Future<void> _loadInitialLink(
    InAppWebViewController? Function() getController,
  ) async {
    final uri = await _appLinks.getInitialLink();
    if (uri == null) return;
    await _loadLink(uri, getController);
  }

  static Future<void> _loadLink(
    Uri uri,
    InAppWebViewController? Function() getController,
  ) async {
    final youtubeUri = YoutubeUrlPolicy.normalizeDeepLink(uri);
    final controller = getController();
    if (youtubeUri == null) return;
    if (controller == null) {
      _pendingLink = youtubeUri;
      return;
    }
    await controller.loadUrl(
      urlRequest: URLRequest(url: WebUri(youtubeUri.toString())),
    );
  }

  static Future<void> onControllerReady(
    InAppWebViewController controller,
  ) async {
    final pendingLink = _pendingLink;
    _pendingLink = null;
    if (pendingLink == null) return;
    await controller.loadUrl(
      urlRequest: URLRequest(url: WebUri(pendingLink.toString())),
    );
  }

  static void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _pendingLink = null;
  }
}
