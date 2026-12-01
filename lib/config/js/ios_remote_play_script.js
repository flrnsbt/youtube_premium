(function () {
    'use strict';

    const hostname = window.location.hostname.toLowerCase();
    if (
        (hostname !== 'youtube.com' && !hostname.endsWith('.youtube.com')) ||
        window.top !== window
    ) {
        return;
    }

    const pendingDiagnostics = [];

    function sendDiagnostic(diagnostic) {
        const bridge = window.flutter_inappwebview;
        if (!bridge || typeof bridge.callHandler !== 'function') return false;

        try {
            const result = bridge.callHandler(
                'youtubeRemotePlayDiagnostic',
                diagnostic
            );
            if (result && typeof result.catch === 'function') {
                result.catch(() => { });
            }
            return true;
        } catch (_) {
            return false;
        }
    }

    function flushDiagnostics() {
        while (pendingDiagnostics.length > 0) {
            if (!sendDiagnostic(pendingDiagnostics[0])) return false;
            pendingDiagnostics.shift();
        }
        const bridge = window.flutter_inappwebview;
        return !!bridge && typeof bridge.callHandler === 'function';
    }

    const log = (message, error) => {
        const detail = error ? ': ' + (error.message || String(error)) : '';
        const diagnostic = '[YouTubeRemotePlay] ' + message + detail;
        console.log(diagnostic);
        if (!flushDiagnostics() || !sendDiagnostic(diagnostic)) {
            if (pendingDiagnostics.length >= 100) pendingDiagnostics.shift();
            pendingDiagnostics.push(diagnostic);
        }
    };

    function findNativeVisibilityStateGetter() {
        let prototype = Object.getPrototypeOf(document);
        while (prototype) {
            const descriptor = Object.getOwnPropertyDescriptor(
                prototype,
                'visibilityState'
            );
            if (descriptor && typeof descriptor.get === 'function') {
                return descriptor.get;
            }
            prototype = Object.getPrototypeOf(prototype);
        }
        return null;
    }

    const nativeVisibilityStateGetter = findNativeVisibilityStateGetter();
    let actualDocumentHidden = document.visibilityState === 'hidden';
    let userPaused = false;
    let userPauseIntentTimer = null;
    let userPauseIntentExpiresAt = 0;
    let visibilitySpoofInstalled = false;
    let appBackgrounding = false;
    let backgroundPlaybackCandidate = null;
    let lastVideoThatWasPlaying = null;

    function getActualVisibilityState() {
        if (nativeVisibilityStateGetter) {
            try {
                return nativeVisibilityStateGetter.call(document);
            } catch (_) { }
        }
        return actualDocumentHidden ? 'hidden' : 'visible';
    }

    function clearUserPauseIntentTimer() {
        if (userPauseIntentTimer !== null) {
            window.clearTimeout(userPauseIntentTimer);
            userPauseIntentTimer = null;
        }
        userPauseIntentExpiresAt = 0;
    }

    function resetUserPauseIntent() {
        userPaused = false;
        clearUserPauseIntentTimer();
    }

    function markUserPauseIntent(event) {
        const path = typeof event.composedPath === 'function'
            ? event.composedPath()
            : [event.target];
        const isPlayerInteraction = path.some(node =>
            node && node.nodeType === 1 && (
                node.tagName === 'VIDEO' ||
                (typeof node.closest === 'function' &&
                    node.closest('.html5-video-player'))
            )
        );
        if (!isPlayerInteraction) return;

        const video = getActiveVideo();
        if (!video) return;
        userPaused = !video.paused;
        clearUserPauseIntentTimer();
        if (!userPaused) return;

        userPauseIntentExpiresAt = Date.now() + 1000;
        userPauseIntentTimer = window.setTimeout(() => {
            if (Date.now() >= userPauseIntentExpiresAt) {
                userPaused = false;
                clearUserPauseIntentTimer();
            }
        }, 1000);
    }

    function installVisibilitySpoof() {
        try {
            Object.defineProperty(document, 'hidden', {
                configurable: true,
                get: () => false,
            });
            Object.defineProperty(document, 'visibilityState', {
                configurable: true,
                get: () => 'visible',
            });
            visibilitySpoofInstalled = true;
            log('Page Visibility API reports visible for background playback workaround.');
        } catch (error) {
            log('Could not override the Page Visibility API', error);
        }

        document.addEventListener('visibilitychange', event => {
            const actualVisibilityState = getActualVisibilityState();
            actualDocumentHidden = actualVisibilityState === 'hidden';
            log(
                'Suppressed page visibilitychange event (actual visibility: ' +
                actualVisibilityState + '): ' +
                describeState(getActiveVideo())
            );
            event.stopImmediatePropagation();
        }, true);
        window.addEventListener('blur', event => {
            log('Suppressed window blur event.');
            event.stopImmediatePropagation();
        }, true);
    }

    if (typeof window.addEventListener === 'function') {
        window.addEventListener(
            'flutterInAppWebViewPlatformReady',
            flushDiagnostics
        );
    }
    let bridgeChecks = 0;
    const bridgeReadyTimer = window.setInterval(() => {
        bridgeChecks += 1;
        if (flushDiagnostics() || bridgeChecks >= 50) {
            window.clearInterval(bridgeReadyTimer);
        }
    }, 100);

    log('Diagnostic script started.');

    function describeState(video) {
        let playbackState = 'unavailable';
        try {
            playbackState = navigator.mediaSession
                ? navigator.mediaSession.playbackState
                : 'not available';
        } catch (_) { }

        const state = {
            visibility: document.visibilityState,
            visibilitySpoofed: visibilitySpoofInstalled,
            mediaSession: playbackState,
        };
        if (video) {
            state.isConnected = video.isConnected;
            state.paused = video.paused;
            state.ended = video.ended;
            state.currentTime = video.currentTime;
            state.readyState = video.readyState;
            state.networkState = video.networkState;
            state.hasCurrentSrc = Boolean(video.currentSrc);
            state.hasSrcAttribute = video.hasAttribute('src');
            state.sourceElementCount = video.querySelectorAll('source[src]').length;
            state.hasSrcObject = Boolean(video.srcObject);
            state.muted = video.muted;
            state.error = video.error
                ? { code: video.error.code, message: video.error.message }
                : null;
        } else {
            state.videoCount = document.querySelectorAll('video').length;
        }
        return JSON.stringify(state);
    }

    function describeVideos() {
        return JSON.stringify(
            Array.from(document.querySelectorAll('video')).map((video, index) => ({
                index: index,
                state: JSON.parse(describeState(video))
            }))
        );
    }

    function installVideoEventLogging() {
        if (window.__youtubeRemotePlayEventsInstalled) return;
        window.__youtubeRemotePlayEventsInstalled = true;

        document.addEventListener('pointerdown', markUserPauseIntent, true);
        ['play', 'playing', 'pause', 'waiting', 'stalled', 'error', 'ended']
            .forEach(eventName => {
                document.addEventListener(eventName, event => {
                    const video = event.target;
                    if (video && video.tagName === 'VIDEO') {
                        if (eventName === 'play' || eventName === 'playing') {
                            resetUserPauseIntent();
                            lastVideoThatWasPlaying = video;
                        }
                        log('Video event ' + eventName + ': ' + describeState(video));
                        if (eventName === 'pause' && !video.ended) {
                            if (userPaused || Date.now() <= userPauseIntentExpiresAt) {
                                userPaused = true;
                                lastVideoThatWasPlaying = null;
                                log('Pause followed an explicit user command; preserving paused state.');
                                return;
                            }
                            if (appBackgrounding && backgroundPlaybackCandidate === video) {
                                window.setTimeout(() => {
                                    if (
                                        appBackgrounding &&
                                        backgroundPlaybackCandidate === video &&
                                        !userPaused &&
                                        !video.ended &&
                                        video.paused
                                    ) {
                                        log('Background transition paused the active video; attempting resume.');
                                        tryResumeVideo(video);
                                    }
                                }, 150);
                                return;
                            }
                            if (getActualVisibilityState() !== 'hidden') {
                                log('Foreground pause detected; leaving playback paused.');
                                return;
                            }
                            window.setTimeout(() => {
                                if (getActualVisibilityState() !== 'hidden') {
                                    log('Background pause recovery canceled after returning to the foreground.');
                                    return;
                                }
                                if (!video.ended && video.paused && !userPaused) {
                                    log('Unexpected pause detected; attempting delayed resume.');
                                    tryResumeVideo(video);
                                }
                            }, 150);
                        }
                    }
                }, true);
            });
    }

    function getActiveVideo() {
        const videos = Array.from(document.querySelectorAll('video'))
            .filter(video => !video.ended);

        return videos.find(video => video.currentTime > 0 && video.readyState >= 2) ||
            videos.find(video => video.readyState >= 2) ||
            videos.find(video => video.currentTime > 0) ||
            videos[0] ||
            null;
    }

    function hasPotentialMedia(video) {
        return Boolean(
            video.currentSrc ||
            video.hasAttribute('src') ||
            video.querySelector('source[src]') ||
            video.srcObject ||
            video.readyState > 0 ||
            video.networkState === 2
        );
    }

    function tryResumeVideo(video) {
        video = video || getActiveVideo();
        if (!video) {
            log('Play fallback found no video element: ' + describeVideos());
            return;
        }
        if (!hasPotentialMedia(video)) {
            log(
                'Play fallback found no selected or loading media source; ' +
                'not calling video.play(). Videos: ' + describeVideos()
            );
            return;
        }
        if (!video.paused) {
            log(
                video.readyState >= 2
                    ? 'Play fallback not needed; video has media data: ' + describeState(video)
                    : 'Video is unpaused but has no media data yet; playback is not confirmed: ' +
                    describeState(video)
            );
            return;
        }

        log('Calling video.play(): ' + describeState(video));

        let playRequest;
        try {
            playRequest = video.play();
        } catch (error) {
            log('video.play() threw an error', error);
            return;
        }

        Promise.resolve(playRequest).then(() => {
            window.setTimeout(() => {
                log('video.play() result after 750ms: ' + describeState(video));
            }, 750);
        }).catch(error => {
            log('video.play() was rejected', error);
        });
    }

    function handleAppLifecycle(state) {
        if (state === 'preparingBackground') {
            const video = getActiveVideo();
            const candidate =
                video && !video.paused && !video.ended
                    ? video
                    : lastVideoThatWasPlaying;
            backgroundPlaybackCandidate =
                candidate && candidate.isConnected && !candidate.ended && !userPaused
                    ? candidate
                    : null;
            appBackgrounding = false;
            log(
                backgroundPlaybackCandidate
                    ? 'App is leaving the foreground while a video is playing.'
                    : 'App is leaving the foreground without active video playback.'
            );
            return;
        }

        if (state === 'background') {
            if (appBackgrounding) return;
            appBackgrounding = true;
            const video = backgroundPlaybackCandidate;
            if (!video || userPaused) return;
            window.setTimeout(() => {
                if (appBackgrounding && !userPaused && !video.ended && video.paused) {
                    log('Background transition paused the active video; attempting resume.');
                    tryResumeVideo(video);
                }
            }, 150);
            return;
        }

        if (state === 'resumed') {
            appBackgrounding = false;
            backgroundPlaybackCandidate = null;
            lastVideoThatWasPlaying = null;
            log('App resumed; clearing background playback state.');
        }
    }

    window.__youtubeRemotePlayHandleAppLifecycle = handleAppLifecycle;

    function install() {
        const mediaSession = navigator.mediaSession;
        if (!mediaSession || typeof mediaSession.setActionHandler !== 'function') {
            return false;
        }
        if (window.__youtubeRemotePlayHookInstalled) return true;

        const originalSetActionHandler = mediaSession.setActionHandler;
        let pagePlayHandler = null;
        let pagePauseHandler = null;

        function handlePauseAction(event) {
            userPaused = true;
            lastVideoThatWasPlaying = null;
            backgroundPlaybackCandidate = null;
            clearUserPauseIntentTimer();
            log('Media Session Pause action received; preserving explicit user pause.');
            if (typeof pagePauseHandler !== 'function') return;
            try {
                return pagePauseHandler.call(mediaSession, event);
            } catch (error) {
                log("YouTube's Pause handler threw an error", error);
            }
        }

        function handlePlayAction(event) {
            resetUserPauseIntent();
            log(
                'Media Session Play action received; YouTube handler ' +
                (typeof pagePlayHandler === 'function' ? 'is registered.' : 'is not registered.') +
                ' State: ' + describeState(getActiveVideo())
            );
            let result;
            if (typeof pagePlayHandler === 'function') {
                try {
                    result = pagePlayHandler.call(mediaSession, event);
                } catch (error) {
                    log("YouTube's Play handler threw an error", error);
                }
            }

            window.setTimeout(tryResumeVideo, 300);
            if (result && typeof result.catch === 'function') {
                result.catch(error => {
                    log("YouTube's Play handler rejected", error);
                    window.setTimeout(tryResumeVideo, 300);
                });
            }
            return result;
        }

        try {
            Object.defineProperty(mediaSession, 'setActionHandler', {
                configurable: true,
                writable: true,
                value: function (action, handler) {
                    if (action === 'pause') {
                        pagePauseHandler = typeof handler === 'function' ? handler : null;
                        log('YouTube ' + (pagePauseHandler ? 'registered' : 'removed') + ' its Pause handler.');
                        return originalSetActionHandler.call(
                            this,
                            action,
                            pagePauseHandler ? handlePauseAction : null
                        );
                    }
                    if (action !== 'play') {
                        return originalSetActionHandler.call(this, action, handler);
                    }

                    pagePlayHandler = typeof handler === 'function' ? handler : null;
                    log('YouTube ' + (pagePlayHandler ? 'registered' : 'removed') + ' its Play handler.');
                    return originalSetActionHandler.call(this, action, handlePlayAction);
                }
            });
        } catch (error) {
            log('Could not wrap the Media Session Play handler', error);
            return false;
        }

        try {
            originalSetActionHandler.call(mediaSession, 'play', handlePlayAction);
        } catch (error) {
            log('Could not register the fallback Play handler', error);
            return false;
        }

        window.__youtubeRemotePlayHookInstalled = true;
        log('Media Session Play handler hook installed.');
        return true;
    }

    installVisibilitySpoof();
    installVideoEventLogging();

    if (install()) return;

    let attempts = 0;
    log('Waiting for the Media Session API and Play handler hook.');
    const retryTimer = window.setInterval(() => {
        attempts += 1;
        if (install()) {
            window.clearInterval(retryTimer);
        } else if (attempts >= 50) {
            window.clearInterval(retryTimer);
            log('Media Session Play handler is unavailable in this WebView after ' + attempts + ' checks.');
        }
    }, 100);
})();