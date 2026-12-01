class YoutubeUrlPolicy {
  static const String appScheme = 'youtubepremium';

  static const Set<String> _youtubeDomains = {
    'youtube.com',
    'youtube-nocookie.com',
    'youtu.be',
  };

  static const String _googleSignInSubDomain = 'accounts.google.';
  static const String _googleConsentSubDomain = 'consent.google.';

  static const Set<String> _customLinkPaths = {
    'channel',
    'live',
    'playlist',
    'shorts',
    'watch',
  };

  static bool isAllowedInWebView(Uri uri) {
    if (uri.scheme != 'http' && uri.scheme != 'https') return false;
    if (uri.userInfo.isNotEmpty) return false;
    final host = uri.host.toLowerCase();
    return _isDomainOrSubdomain(uri.host, _youtubeDomains) ||
        host.startsWith(_googleSignInSubDomain) ||
        host.startsWith(_googleConsentSubDomain);
  }

  static Uri? normalizeDeepLink(Uri uri) {
    if (uri.scheme == 'http' || uri.scheme == 'https') {
      if (!_isDomainOrSubdomain(uri.host, _youtubeDomains) ||
          uri.userInfo.isNotEmpty) {
        return null;
      }
      return uri.replace(scheme: 'https');
    }

    if (uri.scheme != appScheme) return null;

    final host = uri.host.toLowerCase();
    if (_isDomainOrSubdomain(host, _youtubeDomains)) {
      return _asYoutubeUri(host, uri.path, uri);
    }

    if (host.isEmpty) {
      return _asYoutubeUri('www.youtube.com', uri.path, uri);
    }

    if (_customLinkPaths.contains(host)) {
      return _asYoutubeUri('www.youtube.com', '/$host${uri.path}', uri);
    }

    return null;
  }

  static Uri _asYoutubeUri(String host, String path, Uri source) {
    return Uri(
      scheme: 'https',
      host: host,
      path: path,
      query: source.hasQuery ? source.query : null,
      fragment: source.hasFragment ? source.fragment : null,
    );
  }

  static bool _isDomainOrSubdomain(String host, Set<String> domains) {
    final normalizedHost = host.toLowerCase();
    return domains.any(
      (domain) =>
          normalizedHost == domain || normalizedHost.endsWith('.$domain'),
    );
  }
}
