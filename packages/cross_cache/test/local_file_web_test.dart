@TestOn('browser')
library;

import 'dart:typed_data';

import 'package:cross_cache/cross_cache.dart';
import 'package:cross_cache/src/local_file/html.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('readLocalFile (web)', () {
    test('reads the bytes behind a URL', () async {
      expect(
        await readLocalFile('data:application/octet-stream;base64,AQID'),
        Uint8List.fromList([1, 2, 3]),
      );
    });

    test('returns the response body for a non-2xx status', () async {
      // XFile(path) from cross_file 0.3 returned the body whatever the status.
      final crossCache = CrossCache();
      addTearDown(crossCache.dispose);

      expect(
        await crossCache.downloadAndSave('cross_cache_missing_file.png'),
        isA<Uint8List>(),
      );
    });
  });
}
