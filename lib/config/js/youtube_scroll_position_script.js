(function () {
    'use strict';

    if (!/(^|\.)youtube\.com$/i.test(window.location.hostname)) return;
    if (window.__youtubeScrollPositionInstalled) {
        window.__youtubeReportScrollPosition?.();
        return;
    }

    window.__youtubeScrollPositionInstalled = true;
    let lastReportedPosition = null;

    function reportScrollPosition() {
        const bridge = window.flutter_inappwebview;
        if (!bridge || typeof bridge.callHandler !== 'function') return;

        const scrollTop = Math.max(
            Number(window.scrollY) || 0,
            Number(document.documentElement?.scrollTop) || 0,
            Number(document.body?.scrollTop) || 0
        );
        const isAtTop = scrollTop <= 0;
        if (isAtTop === lastReportedPosition) return;

        lastReportedPosition = isAtTop;
        try {
            const result = bridge.callHandler(
                'youtubeScrollPositionChanged',
                isAtTop
            );
            if (result && typeof result.catch === 'function') {
                result.catch(() => {
                    if (lastReportedPosition === isAtTop) {
                        lastReportedPosition = null;
                    }
                });
            }
        } catch (error) {
            lastReportedPosition = null;
        }
    }

    window.__youtubeReportScrollPosition = reportScrollPosition;
    window.addEventListener('scroll', reportScrollPosition, {passive: true});
    window.addEventListener('pageshow', reportScrollPosition);
    window.addEventListener(
        'flutterInAppWebViewPlatformReady',
        reportScrollPosition
    );
    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', reportScrollPosition, {
            once: true
        });
    } else {
        reportScrollPosition();
    }
})();