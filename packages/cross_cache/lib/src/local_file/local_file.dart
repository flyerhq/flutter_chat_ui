import 'dart:typed_data';

/// Default implementation for unsupported platforms.
///
/// Always throws [UnsupportedError].
Future<Uint8List> readLocalFile(String path) {
  throw UnsupportedError(
    'Reading local files is not available in your current platform.',
  );
}
