# Changelog

## 0.0.1

* Initial release.
* `cacheGuard()` — core async caching function with TTL and force refresh support.
* Automatic deduplication of concurrent calls for the same cache key.
* `clearCache()` — clear a specific key or all cached entries.
* `hasCache()` — check if a cache entry exists.
* `getCache()` — synchronously retrieve a cached value.
* `CacheGuardExtension` on `Future` — chain `.cache()` on any future.
