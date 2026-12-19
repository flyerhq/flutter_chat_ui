import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Fetches [path] over HTTP (Web), resolving relative paths against the page.
///
/// Matches how `XFile(path)` read files on web: no custom headers, and the
/// body is returned whatever the status; only a network error throws.
Future<Uint8List> readLocalFile(String path) async {
  final dio = Dio();
  try {
    final response = await dio.get(
      path,
      options: Options(
        responseType: ResponseType.bytes,
        validateStatus: (_) => true,
      ),
    );
    return response.data as Uint8List;
  } finally {
    dio.close();
  }
}
