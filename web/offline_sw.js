'use strict';
// كاش الـshell لتطبيق المندوب.
// بيكاش الملفات المبنية بالـhash بس (main.dart.<hash>.js + الخطوط + الأصول)،
// ومبيكاشش أبدًا index.html ولا flutter_bootstrap.js ولا precache_manifest.json،
// عشان أي نشر جديد يوصل في الزيارة اللي بعدها.
const CACHE = 'sahaba-shell-v1';
const NETWORK_ONLY = new Set([
  '/', '/index.html', '/flutter_bootstrap.js', '/precache_manifest.json',
  '/version.json', '/flutter_service_worker.js', '/manifest.json', '/offline_sw.js',
]);

function isCacheable(pathname) {
  if (NETWORK_ONLY.has(pathname)) return false;
  if (/^\/main\.dart\.[0-9a-f]+\.js$/.test(pathname)) return true;
  if (pathname.indexOf('/assets/') === 0) return !/\/NOTICES\./.test(pathname);
  if (pathname.indexOf('/icons/') === 0) return true;
  return false;
}

self.addEventListener('install', () => {
  self.skipWaiting();
});

async function pruneAgainstManifest() {
  try {
    const res = await fetch('/precache_manifest.json', { cache: 'no-store' });
    if (!res.ok) return;
    const manifest = await res.json();
    const keep = new Set((manifest.entries || []).map((e) => new URL(e.url, self.location.origin).href));
    const cache = await caches.open(CACHE);
    for (const req of await cache.keys()) {
      if (!keep.has(req.url)) await cache.delete(req);
    }
  } catch (e) {
    // لو المانيفست مش متاح، بنسيب الكاش زي ما هو بدل ما نمسحه.
  }
}

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    await self.clients.claim();
    try {
      const res = await fetch('/precache_manifest.json', { cache: 'no-store' });
      if (!res.ok) return;
      const manifest = await res.json();
      const keep = new Set((manifest.entries || []).map((e) => new URL(e.url, self.location.origin).href));
      const cache = await caches.open(CACHE);
      for (const req of await cache.keys()) {
        if (!keep.has(req.url)) await cache.delete(req);
      }
    } catch (e) {
      // لو المانيفست مش متاح، بنسيب الكاش زي ما هو بدل ما نمسحه.
    }
  })());
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  let url;
  try { url = new URL(req.url); } catch (e) { return; }
  if (url.origin !== self.location.origin) return;
  if (req.mode === 'navigate') {
    // كل زيارة بتنضّف مدخلات النشر القديم من الكاش، فالـSW نفسه مش محتاج يتحدّث.
    event.waitUntil(pruneAgainstManifest());
    return;
  }
  if (!isCacheable(url.pathname)) return;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    const hit = await cache.match(req, { ignoreSearch: true });
    if (hit) return hit;
    const res = await fetch(req);
    if (res && res.ok && res.type === 'basic') {
      try { await cache.put(req, res.clone()); } catch (e) {}
    }
    return res;
  })());
});
