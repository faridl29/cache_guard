/// A lightweight Flutter package that caches async results with
/// zero configuration — run once, reuse forever.
///
/// ## Quick Start
///
/// ```dart
/// import 'package:cache_guard/cache_guard.dart';
///
/// // Basic usage
/// final user = await cacheGuard('user', () => api.getUser());
///
/// // With TTL
/// await cacheGuard(
///   'user',
///   () => api.getUser(),
///   ttl: Duration(minutes: 5),
/// );
///
/// // Extension syntax
/// await api.getUser().cache('user');
/// ```
library;

export 'src/cache_guard_impl.dart';
export 'src/extensions.dart';
