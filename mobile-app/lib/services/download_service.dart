import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:open_filex/open_filex.dart';

class DownloadService {
  static const String _storageKey = 'downloaded_resources';

  Future<List<Map<String, dynamic>>> getDownloads() async {
    final prefs = await SharedPreferences.getInstance();
    final records = prefs.getStringList(_storageKey) ?? [];

    final downloads = <Map<String, dynamic>>[];

    for (final record in records) {
      try {
        final item = Map<String, dynamic>.from(jsonDecode(record));
        final file = File(item['path'].toString());

        if (await file.exists()) {
          downloads.add(item);
        }
      } catch (_) {
        // Ignore invalid records.
      }
    }

    return downloads;
  }

  Future<String> downloadFile({
    required int resourceId,
    required String title,
    required String url,
  }) async {
    final response = await http.get(Uri.parse(url));

    if (response.statusCode != 200) {
      throw Exception('Download failed: ${response.statusCode}');
    }

    final directory = await getApplicationDocumentsDirectory();
    final downloadsDirectory = Directory('${directory.path}/downloads');

    if (!await downloadsDirectory.exists()) {
      await downloadsDirectory.create(recursive: true);
    }

    final safeName = title
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');

    final file = File(
      '${downloadsDirectory.path}/resource_$resourceId'
      '_$safeName',
    );

    await file.writeAsBytes(response.bodyBytes);

    final prefs = await SharedPreferences.getInstance();
    final records = prefs.getStringList(_storageKey) ?? [];

    records.removeWhere((record) {
      try {
        final item = jsonDecode(record);
        return item['id'] == resourceId;
      } catch (_) {
        return false;
      }
    });

    records.add(
      jsonEncode({
        'id': resourceId,
        'title': title,
        'path': file.path,
        'sizeBytes': response.bodyBytes.length,
        'downloadedAt': DateTime.now().toIso8601String(),
      }),
    );

    await prefs.setStringList(_storageKey, records);

    return file.path;
  }

  Future<void> openFile(String path) async {
    final file = File(path);

    if (!await file.exists()) {
      throw Exception('Downloaded file not found.');
    }

    await OpenFilex.open(path);
  }

  Future<void> deleteDownload(int resourceId) async {
    final prefs = await SharedPreferences.getInstance();
    final records = prefs.getStringList(_storageKey) ?? [];

    final remaining = <String>[];

    for (final record in records) {
      try {
        final item = jsonDecode(record);

        if (item['id'] == resourceId) {
          final file = File(item['path'].toString());

          if (await file.exists()) {
            await file.delete();
          }
        } else {
          remaining.add(record);
        }
      } catch (_) {
        remaining.add(record);
      }
    }

    await prefs.setStringList(_storageKey, remaining);
  }
}
