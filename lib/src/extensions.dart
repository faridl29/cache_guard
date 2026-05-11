/// Extension on [Future] for a fluent cache syntax.
///
/// Instead of wrapping your call with the `cacheGuard()` function:
/// ```dart
/// await cacheGuard('user', () => api.getUser());
/// ```
///
/// You can chain `.cache()` directly on any future:
/// ```dart
/// await api.getUser().cache('user');
/// ```
library;

import 'cache_guard_impl.dart';

/// Adds a [cache] method to any `Future<T>` for inline caching.
///
/// This allows a more fluent coding style:
///
/// ```dart
/// final user = await api.getUser().cache('user');
/// ```
///
/// Instead of:
///
/// ```dart
/// final user = await cacheGuard('user', () => api.getUser());
/// ```
extension CacheGuardExtension<T> on Future<T> {
  /// Caches the result of this [Future] under the given [key].
  ///
  /// Optionally specify a [ttl] (time-to-live) after which the cached
  /// value expires and the task will be re-executed on the next call.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final user = await api.getUser().cache(
  ///   'user',
  ///   ttl: Duration(minutes: 5),
  /// );
  /// ```
  Future<T> cache(String key, {Duration? ttl}) {
    return cacheGuard<T>(key, () => this, ttl: ttl);
  }
}
