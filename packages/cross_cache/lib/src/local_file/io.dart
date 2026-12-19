import 'dart:io';
import 'dart:typed_data';

/// Reads the file at [path] from the file system (Mobile/Desktop).
Future<Uint8List> readLocalFile(String path) => File(path).readAsBytes();
