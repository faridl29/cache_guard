import 'package:flutter_test/flutter_test.dart';
import 'package:cache_guard/cache_guard.dart';
import 'package:cache_guard/src/cache_store.dart';

void main() {
  // Clean slate before every test.
  setUp(() {
    cacheStore.clear();
    runningTasks.clear();
  });

  group('cacheGuard', () {
    test('executes task and caches result on first call', () async {
      int callCount = 0;

      final result = await cacheGuard<String>('key1', () async {
        callCount++;
        return 'hello';
      });

      expect(result, 'hello');
      expect(callCount, 1);
      expect(hasCache('key1'), isTrue);
    });

    test('returns cached value on subsequent calls', () async {
      int callCount = 0;

      Future<String> task() async {
        callCount++;
        return 'result_$callCount';
      }

      final first = await cacheGuard<String>('key2', task);
      final second = await cacheGuard<String>('key2', task);

      expect(first, 'result_1');
      expect(second, 'result_1'); // Same cached value.
      expect(callCount, 1); // Task only executed once.
    });

    test('supports multiple independent keys', () async {
      final a = await cacheGuard<String>('a', () async => 'alpha');
      final b = await cacheGuard<String>('b', () async => 'beta');

      expect(a, 'alpha');
      expect(b, 'beta');
      expect(hasCache('a'), isTrue);
      expect(hasCache('b'), isTrue);
    });

    test('re-executes task when forceRefresh is true', () async {
      int callCount = 0;

      Future<String> task() async {
        callCount++;
        return 'v$callCount';
      }

      final first = await cacheGuard<String>('fr', task);
      final second = await cacheGuard<String>(
        'fr',
        task,
        forceRefresh: true,
      );

      expect(first, 'v1');
      expect(second, 'v2');
      expect(callCount, 2);
    });

    test('returns cached value when no ttl is provided', () async {
      // Manually insert a cache item.
      cacheStore['old'] = CacheItem<String>('stale');

      final result = await cacheGuard<String>('old', () async => 'fresh');

      // Without TTL, the cached value should still be returned.
      expect(result, 'stale');
    });

    test('re-executes task when TTL has expired', () async {
      int callCount = 0;

      Future<String> task() async {
        callCount++;
        return 'v$callCount';
      }

      await cacheGuard<String>(
        'ttl',
        task,
        ttl: const Duration(milliseconds: 50),
      );
      expect(callCount, 1);

      // Wait for TTL to expire.
      await Future.delayed(const Duration(milliseconds: 100));

      final result = await cacheGuard<String>(
        'ttl',
        task,
        ttl: const Duration(milliseconds: 50),
      );
      expect(result, 'v2');
      expect(callCount, 2);
    });

    test('returns cached value when TTL has not expired', () async {
      int callCount = 0;

      Future<String> task() async {
        callCount++;
        return 'v$callCount';
      }

      await cacheGuard<String>(
        'ttl2',
        task,
        ttl: const Duration(seconds: 10),
      );
      final result = await cacheGuard<String>(
        'ttl2',
        task,
        ttl: const Duration(seconds: 10),
      );

      expect(result, 'v1');
      expect(callCount, 1);
    });

    test('deduplicates concurrent calls for the same key', () async {
      int callCount = 0;

      Future<String> task() async {
        callCount++;
        await Future.delayed(const Duration(milliseconds: 100));
        return 'shared';
      }

      // Fire 3 concurrent calls.
      final results = await Future.wait([
        cacheGuard<String>('dedup', task),
        cacheGuard<String>('dedup', task),
        cacheGuard<String>('dedup', task),
      ]);

      expect(results, ['shared', 'shared', 'shared']);
      expect(callCount, 1); // Only one execution.
    });

    test('cleans up running task on error and allows retry', () async {
      int callCount = 0;

      Future<String> failingTask() async {
        callCount++;
        if (callCount == 1) throw Exception('fail');
        return 'recovered';
      }

      // First call should fail.
      await expectLater(
        cacheGuard<String>('err', failingTask),
        throwsA(isA<Exception>()),
      );

      // Retry should succeed.
      final result = await cacheGuard<String>('err', failingTask);
      expect(result, 'recovered');
      expect(callCount, 2);
    });
  });

  group('clearCache', () {
    test('clears a specific key', () async {
      await cacheGuard<String>('x', () async => 'value');
      expect(hasCache('x'), isTrue);

      clearCache('x');
      expect(hasCache('x'), isFalse);
    });

    test('clears all cache when no key is provided', () async {
      await cacheGuard<String>('a', () async => 'alpha');
      await cacheGuard<String>('b', () async => 'beta');

      clearCache();

      expect(hasCache('a'), isFalse);
      expect(hasCache('b'), isFalse);
    });
  });

  group('hasCache', () {
    test('returns false for non-existent key', () {
      expect(hasCache('nope'), isFalse);
    });

    test('returns true for cached key', () async {
      await cacheGuard<String>('exists', () async => 'yes');
      expect(hasCache('exists'), isTrue);
    });
  });

  group('getCache', () {
    test('returns null for non-existent key', () {
      expect(getCache<String>('missing'), isNull);
    });

    test('returns cached value for existing key', () async {
      await cacheGuard<int>('num', () async => 42);
      expect(getCache<int>('num'), 42);
    });
  });

  group('CacheGuardExtension', () {
    test('.cache() caches result via extension', () async {
      int callCount = 0;

      Future<String> apiCall() async {
        callCount++;
        return 'ext_$callCount';
      }

      final first = await apiCall().cache('ext');
      final second = await apiCall().cache('ext');

      expect(first, 'ext_1');
      expect(second, 'ext_1'); // Cached.
      // apiCall() runs both times (eager Future creation),
      // but cacheGuard returns the cached result.
      expect(callCount, 2);
    });
  });
}
