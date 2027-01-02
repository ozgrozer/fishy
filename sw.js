/* fishy offline cache. Change CACHE_VERSION to discard older caches. */
'use strict';

const SCOPE = self.registration.scope;
const CACHE_PREFIX = 'fishy-' + new URL(SCOPE).pathname + '-';
const CACHE_VERSION = 'v19';
const CACHE_NAME = CACHE_PREFIX + CACHE_VERSION;
const HOME = new URL('index.html', SCOPE).href;
const ASSETS = [
  'index.html',
  'manifest.webmanifest',
  'apple-touch-icon.png',
  'apple-touch-icon-precomposed.png',
  'og.png',
  'icon-192.png',
  'icon-512.png'
].map(function (path) { return new URL(path, SCOPE).href; });

self.addEventListener('install', function (event) {
  event.waitUntil(
    caches.open(CACHE_NAME).then(function (cache) {
      return cache.addAll(ASSETS.map(function (url) {
        return new Request(url, { cache: 'reload' });
      }));
    }).then(function () {
      return self.skipWaiting();
    })
  );
});

self.addEventListener('activate', function (event) {
  event.waitUntil(
    caches.keys().then(function (keys) {
      return Promise.all(keys.map(function (key) {
        if (key.indexOf(CACHE_PREFIX) === 0 && key !== CACHE_NAME) {
          return caches.delete(key);
        }
        return false;
      }));
    }).then(function () {
      return self.clients.claim();
    })
  );
});

self.addEventListener('fetch', function (event) {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;
  url.search = '';
  url.hash = '';
  let key = url.href;
  const scope = new URL(SCOPE);
  if (key === scope.href) key = HOME;
  if (ASSETS.indexOf(key) === -1) return;

  const cachePromise = caches.open(CACHE_NAME);
  const update = fetch(key, { cache: 'no-cache' }).then(function (response) {
    if (response && response.ok && response.type === 'basic') {
      const copy = response.clone();
      return cachePromise.then(function (cache) {
        return cache.put(key, copy);
      }).then(function () {
        return response;
      }, function () {
        return response;
      });
    }
    return response;
  });

  // Keep the worker alive for the background refresh, including when offline.
  event.waitUntil(update.then(function () {}, function () {}));

  // Network first so a newly deployed index.html is used immediately.
  // The cache is only the offline fallback.
  event.respondWith(
    update.then(function (response) {
      if (response) return response;
      return cachePromise.then(function (cache) { return cache.match(key); });
    }).catch(function () {
      return cachePromise.then(function (cache) {
        return cache.match(key);
      }).then(function (cached) {
        if (cached) return cached;
        if (request.mode === 'navigate') {
          return cachePromise.then(function (cache) { return cache.match(HOME); })
            .then(function (home) {
              return home || new Response('fishy is unavailable offline.', { status: 503 });
            });
        }
        return new Response('', { status: 503, statusText: 'Offline' });
      });
    })
  );
});
