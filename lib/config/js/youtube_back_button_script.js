(function () {
    'use strict';

    if (!/(^|\.)youtube\.com$/i.test(window.location.hostname)) return;
    if (window.__youtubePremiumLogoRemoval) {
        window.__youtubePremiumLogoRemoval();
        return;
    }

    const logoSelectors = [
        '#header-bar > header > ytm-home-logo',
        'ytm-home-logo',
        'ytm-topbar-logo-renderer',
        'ytd-topbar-logo-renderer',
        '#logo'
    ];

    const originalDisplayValues = new WeakMap();

    function isHomePage() {
        return window.location.pathname === '/' ||
            window.location.pathname === '/feed/home';
    }

    function updateLogoVisibility() {
        const keepLogoVisible = isHomePage();
        logoSelectors.forEach(selector => {
            document.querySelectorAll(selector).forEach(logo => {
                if (keepLogoVisible) {
                    if (originalDisplayValues.has(logo)) {
                        logo.style.display = originalDisplayValues.get(logo);
                        originalDisplayValues.delete(logo);
                    }
                    return;
                }

                if (!originalDisplayValues.has(logo)) {
                    originalDisplayValues.set(logo, logo.style.display);
                }
                logo.style.display = 'none';
            });
        });
    }

    const observer = new MutationObserver(updateLogoVisibility);
    window.__youtubePremiumLogoRemoval = updateLogoVisibility;
    function observeDocument() {
        if (!document.documentElement) return;
        observer.observe(document.documentElement, {
            childList: true,
            subtree: true
        });
        updateLogoVisibility();
    }

    window.addEventListener('popstate', updateLogoVisibility);
    window.addEventListener('hashchange', updateLogoVisibility);
    document.addEventListener('yt-navigate-finish', updateLogoVisibility);
    document.addEventListener('yt-page-data-updated', updateLogoVisibility);

    if (document.documentElement) {
        observeDocument();
    } else {
        document.addEventListener('DOMContentLoaded', observeDocument, {
            once: true
        });
    }
})();