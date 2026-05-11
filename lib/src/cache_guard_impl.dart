/// Core implementation of the cache_guard package.
///
/// Provides the main [cacheGuard] function along with helper utilities
/// for inspecting, retrieving, and clearing cached values.
library;

import 'cache_store.dart';

/// Executes [task] and caches the result under [key].
///
/// ## Behavior
///
/// * If no cache exists for [key], executes [task], stores the result,
///   and returns it.
/// * If a cached value exists and has not expired, returns the cached
///   value immediately.
/// * If [ttl] is provided and the cached value has expired, re-executes
///   [task].
/// * If [forceRefresh] is `true`, always re-executes [task] regardless
///   of cache state.
/// * If multiple callers request the same [key] concurrently, only one
///   [task] executes — all others await the same [Future]. This prevents
///   duplicate API calls.
///
/// ## Parameters
///
/// * [key] — Unique cache key.
/// * [task] — The async function to execute and cache.
/// * [ttl] — Time-to-live before cache expires. If `null`, cache never
///   expires.
/// * [forceRefresh] — Bypass cache and re-execute the task.
///
/// ## Example
///
/// ```dart
/// final user = await cacheGuard('user', () => api.getUser());
/// ```
///
/// ### With TTL
///
/// ```dart
/// final user = await cacheGuard(
///   'user',
///   () => api.getUser(),
///   ttl: Duration(minutes: 5),
/// );
/// ```
///
/// ### Force refresh
///
/// ```dart
/// final user = await cacheGuard(
///   'user',
///   () => api.getUser(),
///   forceRefresh: true,
/// );
/// ```
Future<T> cacheGuard<T>(
  String key,
  Future<T> Function() task, {
  Duration? ttl,
  bool forceRefresh = false,
}) async {
  // Return cached value if valid and not force-refreshing.
  if (!forceRefresh) {
    final cached = cacheStore[key];
    if (cached != null) {
      // Check TTL expiration if ttl is provided.
      if (ttl == null || !isExpired(cached, ttl)) {
        return cached.data as T;
      }
    }
  }

  // If an identical task is already running, await it instead of
  // spawning a duplicate. This is the key deduplication mechanism.
  if (runningTasks.containsKey(key)) {
    return await runningTasks[key] as T;
  }

  // Execute the task and track it so concurrent callers can share it.
  final future = task().then((result) {
    cacheStore[key] = CacheItem<T>(result);
    runningTasks.remove(key);
    return result;
  }).catchError((Object error) {
    // Clean up on failure so the next call can retry.
    runningTasks.remove(key);
    throw error;
  });

  runningTasks[key] = future;

  return await future;
}

/// Clears cached values.
///
/// If [key] is provided, only the cache entry for that key is removed.
/// If [key] is `null`, **all** cache entries are cleared.
///
/// ## Example
///
/// ```dart
/// // Clear a specific key
/// clearCache('user');
///
/// // Clear everything
/// clearCache();
/// ```
void clearCache([String? key]) {
  if (key != null) {
    cacheStore.remove(key);
  } else {
    cacheStore.clear();
  }
}

/// Returns `true` if a cached value exists for the given [key].
///
/// **Note:** This does not check TTL expiration — it only checks
/// whether a value is present in the store.
///
/// ## Example
///
/// ```dart
/// if (hasCache('user')) {
///   print('User is cached!');
/// }
/// ```
bool hasCache(String key) {
  return cacheStore.containsKey(key);
}

/// Synchronously retrieves the cached value for [key], or `null` if
/// no cached value exists.
///
/// **Note:** This does not check TTL expiration.
///
/// ## Example
///
/// ```dart
/// final user = getCache<User>('user');
/// if (user != null) {
///   print('Cached user: ${user.name}');
/// }
/// ```
T? getCache<T>(String key) {
  final item = cacheStore[key];
  if (item == null) return null;
  return item.data as T;
}
