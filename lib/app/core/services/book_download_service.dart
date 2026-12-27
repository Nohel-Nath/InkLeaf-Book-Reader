import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

/// The server answered the download with something other than success.
class DownloadStatusException implements Exception {
  final int statusCode;

  const DownloadStatusException(this.statusCode);

  @override
  String toString() => 'DownloadStatusException: $statusCode';
}

/// Downloads one file with progress. Cancel by cancelling the stream
/// subscription; an unfinished file is deleted.
class BookDownloadService {
  static const Duration _connectTimeout = Duration(seconds: 30);
  static const Duration _stallTimeout = Duration(seconds: 30);

  /// Progress is reported about every 128 KB, not for every network chunk.
  static const int _reportEvery = 128 * 1024;

  /// Streams `(bytes received, total bytes or null)` while writing [url] to
  /// [target]. The last event has everything received.
  Stream<(int, int?)> download({
    required Uri url,
    required File target,
  }) async* {
    final client = http.Client();
    RandomAccessFile? file;
    var completed = false;
    try {
      final response =
          await client.send(http.Request('GET', url)).timeout(_connectTimeout);
      if (response.statusCode != 200) {
        throw DownloadStatusException(response.statusCode);
      }
      final total = response.contentLength;

      file = await target.open(mode: FileMode.write);
      var received = 0;
      var reported = 0;
      await for (final chunk in response.stream.timeout(_stallTimeout)) {
        await file.writeFrom(chunk);
        received += chunk.length;
        if (received - reported >= _reportEvery) {
          reported = received;
          yield (received, total);
        }
      }
      await file.close();
      file = null;

      if (total != null && received != total) {
        throw const HttpException('The download ended early');
      }
      completed = true;
      yield (received, total);
    } finally {
      client.close();
      await file?.close();
      if (!completed) {
        try {
          if (await target.exists()) await target.delete();
        } on FileSystemException {
          // Left behind; it is only cache.
        }
      }
    }
  }
}
