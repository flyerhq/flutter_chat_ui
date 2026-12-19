import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Fetches [path] over HTTP (Web), resolving relative paths against the page.
///
/// Sends no custom headers, matching how `XFile(path)` read files on web.
Future<Uint8List> readLocalFile(String path) async {
  final dio = Dio();
  try {
    final response = await dio.get(
      path,
      options: Options(responseType: ResponseType.bytes),
    );
    return response.data as Uint8List;
  } finally {
    dio.close();
  }
}
