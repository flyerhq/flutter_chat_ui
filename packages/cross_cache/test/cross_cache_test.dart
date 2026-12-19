import 'dart:io';

import 'package:cross_cache/cross_cache.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import 'transparent_image.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock the path_provider platform channel
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (MethodCall methodCall) async {
          if (methodCall.method == 'getApplicationCacheDirectory') {
            return Directory.systemTemp.path;
          }
          return null;
        },
      );

  group('CrossCache', () {
    const path = 'https://example.com/image.png';

    late Dio dio;
    late CrossCache crossCache;
    late DioAdapter dioAdapter;

    setUp(() async {
      dio = Dio(BaseOptions(headers: {'user-agent': 'test'}));
      crossCache = CrossCache(dio: dio);
      dioAdapter = DioAdapter(dio: dio);

      // Clear the cache directory to ensure clean state
      final cacheDir = Directory('${Directory.systemTemp.path}/cross_cache');
      if (await cacheDir.exists()) {
        await cacheDir.delete(recursive: true);
      }
    });

    tearDown(() {
      crossCache.dispose();
    });

    tearDownAll(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            null,
          );
    });

    test('downloads data using provided headers', () async {
      var requestCount = 0;
      dioAdapter.onGet(path, (server) {
        requestCount++;
        server.reply(200, transparentImage);
      }, headers: {'Authorization': 'Bearer token123'});

      // Test that CrossCache passes custom headers to the network request
      final customHeaders = {'Authorization': 'Bearer token123'};
      final bytes = await crossCache.downloadAndSave(
        path,
        headers: customHeaders,
      );

      expect(requestCount, 1);
      expect(bytes, transparentImage);
    });

    test('caches data correctly', () async {
      var hitCount = 0;
      dioAdapter.onGet(path, (server) {
        hitCount++;
        server.reply(200, transparentImage);
      });

      // First download should trigger the network request and cache the result.
      final bytes1 = await crossCache.downloadAndSave(path);

      // Second call with the same path should return cached data without
      // invoking Dio again.
      final bytes2 = await crossCache.downloadAndSave(path);

      expect(hitCount, 1);
      expect(bytes1, transparentImage);
      expect(bytes2, transparentImage);
    });

    test('reads a local file path and caches it', () async {
      final dir = await Directory.systemTemp.createTemp('cross_cache_local');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });
      final file = File('${dir.path}/image.png');
      await file.writeAsBytes(transparentImage);

      expect(await crossCache.downloadAndSave(file.path), transparentImage);

      // The second call must be served from the cache, not the deleted file.
      await dir.delete(recursive: true);
      expect(await crossCache.downloadAndSave(file.path), transparentImage);
    });

    test('decodes base64 when no file exists at that path', () async {
      expect(
        await crossCache.downloadAndSave('AQID'),
        Uint8List.fromList([1, 2, 3]),
      );
    });

    test('throws when the source is neither a readable path nor base64', () {
      expect(
        () => crossCache.downloadAndSave('not a path or base64!'),
        throwsA(
          predicate((Object e) => e.toString().contains('Invalid source')),
        ),
      );
    });
  });
}
