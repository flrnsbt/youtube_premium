(function () {
    'use strict';

    if (!/(^|\.)youtube\.com$/i.test(window.location.hostname)) return;

    if (window.__youtubeThemeObserverInstalled) {
        window.__youtubeThemeReport?.();
        return;
    }

    window.__youtubeThemeObserverInstalled = true;
    let lastSentTheme = null;
    let themeSyncTimer = null;
    const observedThemeRoots = new WeakSet();

    function getThemeFromBackgroundColor(color) {
        const hexMatch = color.match(/^#([0-9a-f]{3}|[0-9a-f]{6})$/i);
        let channels = null;
        if (hexMatch) {
            const hex = hexMatch[1];
            channels = hex.length === 3
                ? hex.split('').map(channel => parseInt(channel + channel, 16))
                : [0, 2, 4].map(index => parseInt(hex.slice(index, index + 2), 16));
        } else {
            const rgbMatch = color.match(
                /^rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)(?:\s*,\s*([\d.]+))?\s*\)$/i
            );
            if (rgbMatch && rgbMatch[4] !== undefined && Number(rgbMatch[4]) === 0) {
                return null;
            }
            if (rgbMatch) channels = rgbMatch.slice(1, 4).map(Number);
        }

        if (!channels) return null;
        const luminance =
            0.2126 * channels[0] +
            0.7152 * channels[1] +
            0.0722 * channels[2];
        return luminance < 128 ? 'dark' : 'light';
    }

    function getTheme() {
        const appRoots = Array.from(
            document.querySelectorAll('ytd-app, ytm-app')
        );
        const themeRoots = [
            ...appRoots,
            document.body,
            document.documentElement
        ];

        if (themeRoots.some(element =>
            element && (
                element.hasAttribute('dark') ||
                element.classList.contains('dark')
            )
        )) return 'dark';

        if (typeof window.getComputedStyle !== 'function') return null;
        for (const element of themeRoots.filter(Boolean)) {
            const styles = window.getComputedStyle(element);
            const backgroundTheme = getThemeFromBackgroundColor(
                styles.backgroundColor
            );
            if (backgroundTheme !== null) return backgroundTheme;

            const youtubeBackground = styles
                .getPropertyValue('--yt-spec-base-background')
                .trim();
            const youtubeBackgroundTheme = getThemeFromBackgroundColor(
                youtubeBackground
            );
            if (youtubeBackgroundTheme !== null) return youtubeBackgroundTheme;
        }

        if (typeof window.matchMedia === 'function') {
            return window.matchMedia('(prefers-color-scheme: dark)').matches
                ? 'dark'
                : 'light';
        }
        return null;
    }

    function reportTheme() {
        if (document.readyState === 'loading') return;

        const theme = getTheme();
        if (theme === null) return;
        const bridge = window.flutter_inappwebview;
        if (!bridge || typeof bridge.callHandler !== 'function') return;
        if (theme === lastSentTheme) return;

        lastSentTheme = theme;
        try {
            const result = bridge.callHandler('youtubeThemeChanged', theme);
            if (result && typeof result.catch === 'function') {
                result.catch(() => {
                    if (lastSentTheme === theme) lastSentTheme = null;
                });
            }
        } catch (error) {
            lastSentTheme = null;
        }
    }

    function startThemeSync() {
        if (themeSyncTimer !== null) return;
        themeSyncTimer = window.setInterval(() => {
            reportTheme();
        }, 1000);
    }

    window.__youtubeThemeReport = reportTheme;

    const themeObserver = new MutationObserver(reportTheme);
    const rootDiscoveryObserver = new MutationObserver(mutations => {
        const themeRootAdded = mutations.some(mutation =>
            Array.prototype.some.call(mutation.addedNodes, node => {
                if (!node || node.nodeType !== 1) return false;
                const tagName = node.tagName.toLowerCase();
                return tagName === 'body' ||
                    tagName === 'ytd-app' ||
                    tagName === 'ytm-app';
            })
        );
        if (themeRootAdded) observeThemeRoots();
    });

    function observeThemeRoots() {
        const themeRoots = [
            document.documentElement,
            document.body,
            ...document.querySelectorAll('ytd-app, ytm-app')
        ];

        themeRoots.filter(Boolean).forEach(element => {
            if (observedThemeRoots.has(element)) return;
            observedThemeRoots.add(element);
            themeObserver.observe(element, {
                attributes: true,
                attributeFilter: ['dark', 'class', 'style']
            });
        });

        reportTheme();
    }

    function observeAddedThemeRoots() {
        if (!document.documentElement) return;
        rootDiscoveryObserver.observe(document.documentElement, {
            childList: true,
            subtree: true
        });
    }

    observeThemeRoots();
    observeAddedThemeRoots();
    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', observeThemeRoots, {
            once: true
        });
        document.addEventListener('DOMContentLoaded', startThemeSync, {
            once: true
        });
        document.addEventListener('DOMContentLoaded', observeAddedThemeRoots, {
            once: true
        });
    } else {
        startThemeSync();
    }
    window.addEventListener('flutterInAppWebViewPlatformReady', () => {
        reportTheme();
        startThemeSync();
    });
})();