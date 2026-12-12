import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:alict_mobile_app/models/content_models.dart';
import 'package:alict_mobile_app/models/models.dart';
import 'package:alict_mobile_app/screens/student/past_papers/past_papers_tab.dart';
import 'package:alict_mobile_app/screens/teacher/classes_tab.dart';
import 'package:alict_mobile_app/screens/teacher/content_library_screen.dart';
import 'package:alict_mobile_app/services/api_service.dart';
import 'package:alict_mobile_app/services/upload_service.dart';

/// Answers every API call from memory and remembers which paths were called.
class FakeApi extends ApiService {
  final calls = <String>[];

  @override
  Future<dynamic> send(String method, String path, [Object? body]) async {
    calls.add('$method $path');
    if (path == '/uploads/presign') {
      return {'key': 'videos/2026/abc.mp4', 'uploadUrl': 'https://r2.test/put', 'expiresIn': 900};
    }
    if (path == '/classes/teacher/me') {
      return [
        {'id': 1, 'classGroup': {'id': 4, 'name': '2026 A/L Theory', 'schedule': 'Sat 8.00 am',
          'course': {'title': 'A/L ICT 2026', 'medium': 'SINHALA', 'examYear': 2026}}},
      ];
    }
    if (path.startsWith('/videos')) {
      return [
        {'id': 7, 'subjectId': 1, 'topicId': 2, 'title': 'Normalisation explained', 'durationSeconds': 600,
          'sizeBytes': 10485760, 'isPublished': true, 'topic': {'title': 'SQL'}},
      ];
    }
    if (path.startsWith('/resources')) {
      return [
        {'id': 3, 'subjectId': 1, 'topicId': 2, 'title': 'SQL short note', 'type': 'NOTE', 'fileName': 'sql.pdf',
          'mimeType': 'application/pdf', 'sizeBytes': 204800, 'isPublished': false, 'isDownloadable': true},
      ];
    }
    if (path == '/past-papers/years') return [2024, 2025];
    if (path.startsWith('/past-papers')) {
      return [
        // Same shape as Member 3's API: hasScheme instead of R2 keys, topics as a flat list.
        {'id': 11, 'year': 2025, 'title': '2025 Paper I', 'paperType': 'PAST_PAPER', 'paperPart': 'PAPER_I',
          'medium': 'SINHALA', 'isDownloadable': false, 'hasScheme': true,
          'topics': [{'id': 2, 'title': 'SQL'}]},
        {'id': 12, 'year': 2024, 'title': '2024 Paper II', 'paperType': 'PAST_PAPER', 'paperPart': 'PAPER_II',
          'medium': 'SINHALA', 'isDownloadable': true, 'hasScheme': false, 'topics': []},
      ];
    }
    if (path.startsWith('/activity/me')) {
      return [{'id': 1, 'type': 'PAST_PAPER_VIEW', 'refId': 11, 'title': '2025 Paper I'}];
    }
    return <dynamic>[];
  }

  @override
  Future<List<Subject>> getSubjects({String search = ''}) async => [Subject(id: 1, code: 'ICT', name: 'ICT')];
  @override
  Future<List<TopicNode>> getTopicTree(int subjectId) async => [TopicNode(id: 2, title: 'SQL')];
  @override
  Future<List<Lesson>> getMyLessons({int? subjectId}) async =>
      [Lesson(id: 1, subjectId: 1, topicId: 2, title: 'SELECT basics', subjectCode: 'ICT', topicTitle: 'SQL')];
}

Widget app(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  // ---------- Upload service ----------
  test('content type comes from the file extension', () {
    expect(UploadService.contentTypeFor('lesson.MP4'), 'video/mp4');
    expect(UploadService.contentTypeFor('notes.pdf'), 'application/pdf');
    expect(UploadService.contentTypeFor('virus.exe'), isNull);
  });

  test('a too-large video gets a friendly message before anything is sent', () {
    expect(
      () => UploadService.checkFile(kind: 'video', fileName: 'big.mp4', size: 501 * 1024 * 1024),
      throwsA(predicate((e) => '$e'.contains('File too large (max 500 MB)'))),
    );
  });

  test('upload: presign, PUT to R2 with progress, return the key', () async {
    final dir = await Directory.systemTemp.createTemp('upload_test');
    final file = File('${dir.path}/clip.mp4')..writeAsBytesSync(List.filled(200000, 1));
    late http.BaseRequest put;
    var putBytes = 0;
    final client = MockClient((req) async {
      put = req;
      putBytes = req.bodyBytes.length;
      return http.Response('', 200);
    });
    final api = FakeApi();
    final progress = <double>[];

    final key = await UploadService(api, client: client)
        .upload(file, kind: 'video', contentType: 'video/mp4', onProgress: progress.add);

    expect(key, 'videos/2026/abc.mp4');
    expect(api.calls.first, 'POST /uploads/presign');
    expect(put.method, 'PUT');
    expect(put.url.toString(), 'https://r2.test/put');
    expect(put.headers['Content-Type'], 'video/mp4');
    expect(putBytes, 200000);
    expect(progress.last, 1.0);
    await dir.delete(recursive: true);
  });

  test('upload: an R2 error becomes a readable exception', () async {
    final dir = await Directory.systemTemp.createTemp('upload_test');
    final file = File('${dir.path}/clip.mp4')..writeAsBytesSync([1, 2, 3]);
    final client = MockClient((_) async => http.Response('denied', 403));
    await expectLater(
      UploadService(FakeApi(), client: client).upload(file, kind: 'video', contentType: 'video/mp4', onProgress: (_) {}),
      throwsA(predicate((e) => '$e'.contains('expired'))),
    );
  });

  // ---------- Models ----------
  test('resource and past paper JSON parsing', () {
    final r = ResourceItem.fromJson({'id': 1, 'subjectId': 1, 'title': 'T', 'type': 'SUPPLEMENTARY',
      'fileName': 'a.png', 'mimeType': 'image/png', 'sizeBytes': 2048, 'isBookmarked': true});
    expect(r.type, ResourceKind.supplementary);
    expect(r.isImage, isTrue);
    expect(r.isBookmarked, isTrue);
    expect(formatBytes(2048), '2 KB');
    final p = PastPaperItem.fromJson({'id': 1, 'year': 2025, 'paperPart': 'PAPER_I', 'paperType': 'MODEL_PAPER', 'hasScheme': true,
      'topics': [{'id': 2, 'title': 'SQL'}]});
    expect(p.partLabel, 'Paper I');
    expect(p.isModelPaper, isTrue);
    expect(p.hasScheme, isTrue);
    expect(p.topicTitles, ['SQL']);
  });

  // ---------- Teacher screens ----------
  testWidgets('classes tab shows My Classes cards', (tester) async {
    await tester.pumpWidget(app(ClassesTab(api: FakeApi())));
    await tester.pumpAndSettle();
    expect(find.text('2026 A/L Theory'), findsOneWidget);
    expect(find.text('Sat 8.00 am'), findsOneWidget);
  });

  testWidgets('content library lists notes, videos and lessons and filters by chip', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(ContentLibraryScreen(api: FakeApi())));
    await tester.pumpAndSettle();
    expect(find.text('SQL short note'), findsOneWidget);
    expect(find.text('Normalisation explained'), findsOneWidget);
    expect(find.text('SELECT basics'), findsOneWidget);
    expect(find.text('Private'), findsOneWidget); // the unpublished note

    await tester.tap(find.text('Videos'));
    await tester.pumpAndSettle();
    expect(find.text('Normalisation explained'), findsOneWidget);
    expect(find.text('SQL short note'), findsNothing);
  });

  testWidgets('Upload Content opens the Note / Supplementary / Video sheet', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(ContentLibraryScreen(api: FakeApi())));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('uploadContent')));
    await tester.pumpAndSettle();
    expect(find.text('Note PDF'), findsOneWidget);
    expect(find.text('Supplementary'), findsOneWidget);
    expect(find.text('Video'), findsOneWidget);
  });

  // ---------- Student past papers ----------
  testWidgets('past papers: year cards, hidden download, marking scheme button', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(PastPapersTab(api: FakeApi())));
    await tester.pumpAndSettle();
    expect(find.text('2025 · A/L ICT Paper I'), findsOneWidget);
    expect(find.text('2024 · A/L ICT Paper II'), findsOneWidget);
    expect(find.byKey(const Key('download11')), findsNothing); // view-only paper
    expect(find.byKey(const Key('download12')), findsOneWidget);
    expect(find.byKey(const Key('scheme11')), findsOneWidget);
    expect(find.byKey(const Key('scheme12')), findsNothing); // no scheme uploaded
    expect(find.text('Recently Viewed'), findsOneWidget);
  });

  testWidgets('past papers: Model paper chip and marking scheme banner filter the list', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final api = FakeApi();
    await tester.pumpWidget(app(PastPapersTab(api: api)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Model paper'));
    await tester.pumpAndSettle();
    expect(api.calls.any((c) => c.contains('paperType=MODEL_PAPER')), isTrue);

    await tester.tap(find.byKey(const Key('schemesBanner')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('paper12')), findsNothing); // 2024 has no scheme
    expect(find.byKey(const Key('paper11')), findsOneWidget);
  });
}