import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_premium/config/youtube_navigation_state.dart';

void main() {
  group('YoutubeNavigationState', () {
    test('hides Home on the homepage, even with browser history', () {
      final state = YoutubeNavigationState()
        ..observeUrl(Uri.parse('https://www.youtube.com/'))
        ..updateCanGoBack(true);

      expect(state.isHomePage, isTrue);
      expect(state.shouldShowBackButton, isFalse);
      expect(state.shouldShowHomeButton, isFalse);
    });

    test('keeps Home hidden on the homepage regardless of scroll position', () {
      final state = YoutubeNavigationState()
        ..observeUrl(Uri.parse('https://www.youtube.com/'))
        ..updateScrollPosition(false);

      expect(state.shouldShowHomeButton, isFalse);

      state.updateScrollPosition(true);
      expect(state.shouldShowHomeButton, isFalse);
    });

    test('shows only Back on the first video page after home', () {
      final state = YoutubeNavigationState()
        ..observeUrl(Uri.parse('https://www.youtube.com/'))
        ..observeUrl(Uri.parse('https://www.youtube.com/watch?v=abc'))
        ..updateCanGoBack(true);

      expect(state.isHomePage, isFalse);
      expect(state.stackLength, 2);
      expect(state.shouldShowBackButton, isTrue);
      expect(state.shouldShowHomeButton, isFalse);
    });

    test('shows Home after navigating to a second video page', () {
      final state = YoutubeNavigationState()
        ..observeUrl(Uri.parse('https://www.youtube.com/'))
        ..observeUrl(Uri.parse('https://www.youtube.com/watch?v=abc'))
        ..observeUrl(Uri.parse('https://www.youtube.com/watch?v=def'))
        ..updateCanGoBack(true);

      expect(state.stackLength, 3);
      expect(state.shouldShowBackButton, isTrue);
      expect(state.shouldShowHomeButton, isTrue);
    });

    test('hides navigation controls when navigation goes back to root', () {
      final state = YoutubeNavigationState()
        ..observeUrl(Uri.parse('https://www.youtube.com/'))
        ..observeUrl(Uri.parse('https://www.youtube.com/watch?v=abc'))
        ..updateCanGoBack(true)
        ..observeUrl(Uri.parse('https://www.youtube.com/'));

      expect(state.isHomePage, isTrue);
      expect(state.stackLength, 1);
      expect(state.shouldShowBackButton, isFalse);
      expect(state.shouldShowHomeButton, isFalse);
    });

    test('shows Back without Home for a single-entry video history', () {
      final state = YoutubeNavigationState()
        ..observeUrl(Uri.parse('https://www.youtube.com/watch?v=abc'))
        ..updateCanGoBack(true);

      expect(state.shouldShowBackButton, isTrue);
      expect(state.shouldShowHomeButton, isFalse);
    });

    test(
      'hides navigation controls on settings and bottom navigation roots',
      () {
        for (final path in [
          '/account',
          '/feed/subscriptions',
          '/feed/you',
          '/feed/library',
          '/shorts',
          '/@',
        ]) {
          final state = YoutubeNavigationState()
            ..observeUrl(Uri.parse('https://www.youtube.com/'))
            ..observeUrl(Uri.parse('https://www.youtube.com/watch?v=abc'))
            ..observeUrl(Uri.parse('https://www.youtube.com/watch?v=def'))
            ..observeUrl(Uri.parse('https://www.youtube.com$path'))
            ..updateCanGoBack(true);

          expect(state.shouldShowBackButton, isFalse, reason: path);
          expect(state.shouldShowHomeButton, isFalse, reason: path);
        }
      },
    );

    test('shows navigation controls on video and channel detail pages', () {
      for (final url in [
        'https://www.youtube.com/watch?v=abc',
        'https://www.youtube.com/shorts/abc',
        'https://www.youtube.com/channel/channel-id',
        'https://www.youtube.com/@creator',
        'https://www.youtube.com/playlist?list=PLabc',
      ]) {
        final state = YoutubeNavigationState()
          ..observeUrl(Uri.parse('https://www.youtube.com/'))
          ..observeUrl(Uri.parse('https://www.youtube.com/watch?v=before'))
          ..observeUrl(Uri.parse(url))
          ..updateCanGoBack(true);

        expect(state.shouldShowBackButton, isTrue, reason: url);
        expect(state.shouldShowHomeButton, isTrue, reason: url);
      }
    });
  });
}
