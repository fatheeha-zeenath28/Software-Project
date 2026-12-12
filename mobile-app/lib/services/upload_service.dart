import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'api_service.dart';

/// The 3-step upload:
///   1. POST /uploads/presign  → the server checks type + size and returns a short-lived PUT URL and a key
///   2. PUT the bytes straight to Cloudflare R2 (they never pass through our backend)
///   3. the caller POSTs the metadata with the key (e.g. POST /videos); the backend calls verifyUpload
class UploadService {
  UploadService(this.api, {http.Client? client}) : _client = client ?? http.Client();
  final ApiService api;
  final http.Client _client;

  static const _mb = 1024 * 1024;

  /// Same limits as backend/src/storage/storage.rules.ts, so we can fail fast with a friendly message.
  static const maxBytes = {
    'video': 500 * _mb,
    'resource': 25 * _mb,
    'past-paper': 20 * _mb,
    'marking-scheme': 20 * _mb,
  };

  static const _types = {
    '.mp4': 'video/mp4',
    '.webm': 'video/webm',
    '.mov': 'video/quicktime',
    '.pdf': 'application/pdf',
    '.docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    '.pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    '.png': 'image/png',
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
  };

  /// file_picker doesn't give a MIME type, so work it out from the extension.
  static String? contentTypeFor(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot < 0) return null;
    return _types[fileName.substring(dot).toLowerCase()];
  }

  /// Throws a user-friendly Exception if the file breaks the rules before we even ask the server.
  static void checkFile({required String kind, required String fileName, required int size}) {
    final max = maxBytes[kind]!;
    if (size <= 0) throw Exception('The file is empty.');
    if (size > max) throw Exception('File too large (max ${max ~/ _mb} MB)');
    if (contentTypeFor(fileName) == null) throw Exception('This file type is not supported.');
  }

  /// Returns the R2 storage key after the file is uploaded.
  Future<String> upload(File file, {required String kind, required String contentType,
      required void Function(double) onProgress}) async {
    final size = await file.length();
    final fileName = file.path.split(Platform.pathSeparator).last;
    checkFile(kind: kind, fileName: fileName, size: size);

    // Step 1: ask our backend for a presigned URL (ApiService.send turns 400s into readable errors).
    final presign = await api.send('POST', '/uploads/presign', {
      'kind': kind,
      'fileName': fileName,
      'contentType': contentType,
      'sizeBytes': size,
    }) as Map<String, dynamic>;

    // Step 2: stream the file to R2 and report progress chunk by chunk.
    final req = http.StreamedRequest('PUT', Uri.parse(presign['uploadUrl'] as String))
      ..headers['Content-Type'] = contentType // must match what was signed, or R2 answers 403
      ..contentLength = size;
    var sent = 0;
    onProgress(0);
    file.openRead().listen(
      (chunk) {
        sent += chunk.length;
        onProgress(sent / size);
        req.sink.add(chunk);
      },
      onDone: req.sink.close,
      onError: req.sink.addError,
      cancelOnError: true,
    );

    http.StreamedResponse res;
    try {
      res = await _client.send(req).timeout(const Duration(minutes: 30));
    } on TimeoutException {
      throw Exception('Upload timed out. Try again on a faster connection.');
    } on SocketException {
      throw Exception('Upload failed: no internet connection.');
    }
    await res.stream.drain<void>();
    if (res.statusCode == 403) throw Exception('Upload link expired or was rejected. Please try again.');
    if (res.statusCode < 200 || res.statusCode >= 300) throw Exception('Upload failed (${res.statusCode})');
    return presign['key'] as String;
  }
}