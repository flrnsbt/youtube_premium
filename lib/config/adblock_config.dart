class AdBlockConfig {
  static const String adBlockScript = '''
    (function() {
      'use strict';
      
      // Block ad-related network requests by overriding fetch
      const originalFetch = window.fetch;
      window.fetch = function() {
        const url = arguments[0];
        if (typeof url === 'string') {
          if (url.includes('googleads') || url.includes('doubleclick') || 
              url.includes('youtube.com/api/stats/ads') || url.includes('/pagead/') ||
              url.includes('adsystem') || url.includes('adservice') ||
              url.includes('googlesyndication') || url.includes('googletag') ||
              url.includes('/get_midroll_') || url.includes('ad_break') ||
              url.includes('instream_ad') || url.includes('adsense')) {
            return Promise.reject(new Error('Ad blocked'));
          }
        }
        return originalFetch.apply(this, arguments);
      };
      
      // Block XMLHttpRequest
      const originalXHROpen = XMLHttpRequest.prototype.open;
      XMLHttpRequest.prototype.open = function(method, url) {
        if (typeof url === 'string') {
          if (url.includes('googleads') || url.includes('doubleclick') || 
              url.includes('youtube.com/api/stats/ads') || url.includes('/pagead/') ||
              url.includes('adservice')) {
            this._blocked = true;
            return;
          }
        }
        return originalXHROpen.apply(this, arguments);
      };
      
      const originalXHRSend = XMLHttpRequest.prototype.send;
      XMLHttpRequest.prototype.send = function() {
        if (this._blocked) {
          return;
        }
        return originalXHRSend.apply(this, arguments);
      };
      
      // Remove ad elements
      function removeAds() {
        const adSelectors = [
          'ytd-display-ad-renderer',
          'ytd-promoted-sparkles-web-renderer',
          'ytd-promoted-video-renderer',
          'ytd-ad-slot-renderer',
          '#player-ads',
          '.video-ads',
          '.ytp-ad-module',
          '.ytp-ad-overlay-container',
          '.ytp-ad-text-overlay',
          '.ytp-ad-skip-button-container',
          '.ytp-ad-preview-container',
          'ytd-banner-promo-renderer',
          'ytd-statement-banner-renderer',
          'tp-yt-iron-overlay-backdrop'
        ];
        
        adSelectors.forEach(selector => {
          const elements = document.querySelectorAll(selector);
          elements.forEach(el => {
            el.style.display = 'none';
            el.remove();
          });
        });
        
        // Skip video ads
        const skipButton = document.querySelector('.ytp-ad-skip-button, .ytp-skip-ad-button');
        if (skipButton) {
          skipButton.click();
        }
        
        // Speed up ad videos if possible
        const adVideo = document.querySelector('.ad-showing video');
        if (adVideo) {
          adVideo.muted = true;
          adVideo.playbackRate = 16;
        }
      }
      
      // Run ad removal repeatedly
      removeAds();
      setInterval(removeAds, 500);
      
      // Observer for dynamic content
      const observer = new MutationObserver(removeAds);
      observer.observe(document.documentElement, {
        childList: true,
        subtree: true
      });
    })();
  ''';
}
