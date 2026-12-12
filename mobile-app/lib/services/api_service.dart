import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/models.dart';
import '../models/content_models.dart';

class ApiService {
  ApiService({this.userId = 0});

  /// The test user the app is acting as. Set on the role screen.
  /// Replaced by a real login token in Sprint 06.
  int userId;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'x-user-id': '$userId',
  };

  Future<dynamic> send(String method, String path, [Object? body]) async {
    http.Response res;
    try {
      final req = http.Request(
        method,
        Uri.parse('${AppConfig.apiBaseUrl}$path'),
      )..headers.addAll(_headers);
      if (body != null) req.body = jsonEncode(body);
      res = await http.Response.fromStream(
        await req.send().timeout(const Duration(seconds: 15)),
      );
    } catch (_) {
      throw Exception(
        'Cannot reach the server. Check your connection and API URL.',
      );
    }
    final data = res.body.isEmpty ? null : jsonDecode(res.body);
    if (res.statusCode >= 400) {
      final msg = data is Map ? data['message'] : null;
      throw Exception(msg is List ? msg.join(', ') : (msg ?? 'Request failed'));
    }
    return data;
  }

  // ---------- Used by both roles ----------
  Future<List<Subject>> getSubjects({String search = ''}) async {
    final q = search.isEmpty
        ? ''
        : '?search=${Uri.encodeQueryComponent(search)}';
    return (await send('GET', '/subjects$q') as List)
        .map((e) => Subject.fromJson(e))
        .toList();
  }

  // ---------- Student screens ----------
  Future<List<Course>> getCourses(int subjectId) async =>
      (await send('GET', '/courses?subjectId=$subjectId') as List)
          .map((e) => Course.fromJson(e))
          .toList();

  Future<List<ClassGroup>> getClasses(int courseId) async =>
      (await send('GET', '/classes?courseId=$courseId') as List)
          .map((e) => ClassGroup.fromJson(e))
          .toList();

  Future<List<TopicNode>> getSyllabus(int subjectId) async => (await send(
    'GET',
    '/topics/tree?subjectId=$subjectId&includeLessons=true',
  ) as List).map((e) => TopicNode.fromJson(e)).toList();

  Future<LessonDetail> getLesson(int id) async =>
      LessonDetail.fromJson(await send('GET', '/lessons/$id'));

  Future<Map<String, dynamic>?> getContinueLearning() async {
    final data = await send('GET', '/learning/continue');
    return data == null ? null : Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getLearningSummary() async {
    final data = await send('GET', '/learning/summary');
    return Map<String, dynamic>.from(data);
  }

  Future<List<Map<String, dynamic>>> getRecentActivity({
    String? type,
    int limit = 5,
  }) async {
    final queryParameters = <String, String>{
      'limit': '$limit',
      if (type != null && type.isNotEmpty) 'type': type,
    };

    final q = Uri(queryParameters: queryParameters).query;
    final data = await send('GET', '/activity/me?$q');

    if (data is! List) {
      throw Exception('Invalid activity response from server.');
    }

    return data.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<List<Map<String, dynamic>>> getLearningHistory({int limit = 100}) {
    return getRecentActivity(limit: limit);
  }

  // ---------- Student Resource Library ----------

  Future<List<ResourceItem>> getResources({
    String search = '',
    int? subjectId,
    int? topicId,
    String? type,
  }) async {
    final query = <String, String>{
      if (search.isNotEmpty) 'search': search,
      if (subjectId != null) 'subjectId': '$subjectId',
      if (topicId != null) 'topicId': '$topicId',
      if (type != null) 'type': type,
    };

    final path = Uri(
      path: '/resources',
      queryParameters: query.isEmpty ? null : query,
    ).toString();

    final data = await send('GET', path);

    if (data is! List) {
      throw Exception('Invalid resources response from server.');
    }

    return data
        .map((item) => ResourceItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<String> getResourceFileUrl(
    int resourceId, {
    bool download = false,
  }) async {
    final path =
        '/resources/$resourceId/file-url'
        '${download ? '?download=true' : ''}';

    final data = await send('GET', path);

    if (data is! Map || data['url'] == null) {
      throw Exception('Could not get resource file URL.');
    }

    return data['url'].toString();
  }

  Future<void> bookmarkResource(int resourceId) async {
    await send('POST', '/resources/$resourceId/bookmark');
  }

  Future<void> removeResourceBookmark(int resourceId) async {
    await send('DELETE', '/resources/$resourceId/bookmark');
  }

  Future<List<ResourceItem>> getBookmarkedResources() async {
    final data = await send('GET', '/resources/bookmarks/me');

    if (data is! List) {
      throw Exception('Invalid bookmarks response from server.');
    }

    return data
        .map((item) => ResourceItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  // ---------- Teacher screens ----------
  Future<List<TopicNode>> getTopicTree(int subjectId) async =>
      (await send('GET', '/topics/tree?subjectId=$subjectId') as List)
          .map((e) => TopicNode.fromJson(e))
          .toList();

  Future<List<Lesson>> getMyLessons({int? subjectId}) async {
    final q = subjectId == null ? '' : '&subjectId=$subjectId';
    return (await send('GET', '/lessons?mine=true$q') as List)
        .map((e) => Lesson.fromJson(e))
        .toList();
  }

  Future<void> createLesson(LessonInput input) async =>
      send('POST', '/lessons', input.toJson());
  Future<void> updateLesson(int id, LessonInput input) async =>
      send('PATCH', '/lessons/$id', input.toJson());
  Future<void> deleteLesson(int id) async => send('DELETE', '/lessons/$id');
}
