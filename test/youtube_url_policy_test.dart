import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_premium/config/youtube_url_policy.dart';

void main() {
  group('YoutubeUrlPolicy.isAllowedInWebView', () {
    test('allows YouTube and Google sign-in URLs', () {
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(Uri.parse('https://m.youtube.com')),
        isTrue,
      );
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(
          Uri.parse('https://accounts.google.com'),
        ),
        isTrue,
      );
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(
          Uri.parse('https://consent.google.com'),
        ),
        isTrue,
      );
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(
          Uri.parse('https://accounts.google.fr'),
        ),
        isTrue,
      );
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(
          Uri.parse('https://consent.google.co.uk'),
        ),
        isTrue,
      );
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(
          Uri.parse('https://www.google.com'),
        ),
        isFalse,
      );
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(Uri.parse('https://gstatic.com')),
        isFalse,
      );
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(
          Uri.parse('https://googleusercontent.com'),
        ),
        isFalse,
      );
    });

    test('rejects spoofed domains, userinfo, and non-web schemes', () {
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(
          Uri.parse('https://youtube.com.attacker.example'),
        ),
        isFalse,
      );
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(
          Uri.parse('https://accounts.google.attacker.com'),
        ),
        isFalse,
      );
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(
          Uri.parse('https://consent.google.com.attacker.example'),
        ),
        isFalse,
      );
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(
          Uri.parse('https://user@www.youtube.com'),
        ),
        isFalse,
      );
      expect(
        YoutubeUrlPolicy.isAllowedInWebView(
          Uri.parse('javascript://youtube.com'),
        ),
        isFalse,
      );
    });
  });

  group('YoutubeUrlPolicy.normalizeDeepLink', () {
    test('keeps secure YouTube URLs', () {
      expect(
        YoutubeUrlPolicy.normalizeDeepLink(
          Uri.parse('https://youtu.be/video-id?t=5'),
        ),
        Uri.parse('https://youtu.be/video-id?t=5'),
      );
    });

    test('converts registered app-scheme watch links', () {
      expect(
        YoutubeUrlPolicy.normalizeDeepLink(
          Uri.parse('youtubepremium://watch?v=video-id'),
        ),
        Uri.parse('https://www.youtube.com/watch?v=video-id'),
      );
    });

    test('rejects untrusted domains and unrelated schemes', () {
      expect(
        YoutubeUrlPolicy.normalizeDeepLink(
          Uri.parse('https://youtube.com.attacker.example/watch?v=x'),
        ),
        isNull,
      );
      expect(
        YoutubeUrlPolicy.normalizeDeepLink(
          Uri.parse('youtubepremium://youtube.com.attacker.example/watch?v=x'),
        ),
        isNull,
      );
      expect(
        YoutubeUrlPolicy.normalizeDeepLink(
          Uri.parse('otherapp://watch?v=video-id'),
        ),
        isNull,
      );
    });
  });
}
