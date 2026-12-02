class YoutubeNavigationState {
  final List<Uri> _stack = [];
  Uri? _currentUrl;
  bool _canGoBack = false;
  bool _isAtTop = true;

  bool get canGoBack => _canGoBack;

  bool get isHomePage => _currentUrl == null || _isHomeUrl(_currentUrl!);

  bool get shouldShowBackButton => _isDetailPage(_currentUrl) && _canGoBack;

  bool get shouldShowHomeButton =>
      _isDetailPage(_currentUrl) && _stack.length > 2;

  int get stackLength => _stack.length;

  bool observeUrl(Uri? url) {
    if (url == null) return false;

    final normalizedUrl = url.replace(fragment: '');
    final routeChanged = _currentUrl != normalizedUrl;
    final previousStackLength = _stack.length;
    _currentUrl = normalizedUrl;

    if (_isHomeUrl(normalizedUrl)) {
      _stack
        ..clear()
        ..add(normalizedUrl);
    } else {
      final previousIndex = _stack.lastIndexWhere(
        (entry) => entry == normalizedUrl,
      );
      if (previousIndex >= 0 && previousIndex < _stack.length - 1) {
        _stack.removeRange(previousIndex + 1, _stack.length);
      } else if (previousIndex < 0) {
        _stack.add(normalizedUrl);
      }
    }

    return routeChanged || previousStackLength != _stack.length;
  }

  bool updateCanGoBack(bool canGoBack) {
    if (_canGoBack == canGoBack) return false;
    _canGoBack = canGoBack;
    return true;
  }

  bool updateScrollPosition(bool isAtTop) {
    if (_isAtTop == isAtTop) return false;
    _isAtTop = isAtTop;
    return true;
  }

  static bool _isHomeUrl(Uri url) {
    final host = url.host.toLowerCase();
    final isYouTubeHost =
        host == 'youtube.com' || host.endsWith('.youtube.com');
    return isYouTubeHost &&
        (url.path.isEmpty || url.path == '/' || url.path == '/feed/home');
  }

  static bool _isDetailPage(Uri? url) {
    if (url == null) return false;

    final host = url.host.toLowerCase();
    if (host != 'youtube.com' && !host.endsWith('.youtube.com')) return false;

    final pathSegments = url.pathSegments;
    if (pathSegments.isEmpty) return false;

    final firstSegment = pathSegments.first.toLowerCase();
    final hasSecondSegment =
        pathSegments.length > 1 && pathSegments[1].isNotEmpty;

    return switch (firstSegment) {
      'watch' => url.queryParameters['v']?.isNotEmpty ?? false,
      'shorts' || 'live' || 'clip' => hasSecondSegment,
      'channel' || 'c' || 'user' => hasSecondSegment,
      'playlist' => url.queryParameters['list']?.isNotEmpty ?? false,
      _ => pathSegments.first.startsWith('@') && pathSegments.first.length > 1,
    };
  }
}
