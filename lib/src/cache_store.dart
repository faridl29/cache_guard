/// Internal cache storage for [cacheGuard].
///
/// This file contains the in-memory cache store used to hold
/// cached values and track running tasks to prevent duplicate execution.
library;

/// Represents a single cached item with its creation timestamp.
///
/// Used internally to track when a value was cached so that
/// TTL-based expiration can be evaluated.
class CacheItem<T> {
  /// The cached data.
  final T data;

  /// The time this item was created/cached.
  final DateTime createdAt;

  /// Creates a new [CacheItem] with the given [data].
  ///
  /// The [createdAt] timestamp is automatically set to [DateTime.now].
  CacheItem(this.data) : createdAt = DateTime.now();
}

/// Global in-memory cache store.
///
/// Maps cache keys to their corresponding [CacheItem] values.
/// This is the single source of truth for all cached data.
final Map<String, CacheItem<dynamic>> cacheStore = {};

/// Tracks currently running async tasks by key.
///
/// When multiple callers request the same key simultaneously,
/// only one task executes — the others await the same [Future].
/// This prevents duplicate network calls and race conditions.
final Map<String, Future<dynamic>> runningTasks = {};

/// Checks whether a [CacheItem] has expired based on the given [ttl].
///
/// Returns `true` if the elapsed time since [item.createdAt] exceeds [ttl].
bool isExpired(CacheItem<dynamic> item, Duration ttl) {
  return DateTime.now().difference(item.createdAt) > ttl;
}
