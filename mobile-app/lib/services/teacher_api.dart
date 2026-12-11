import '../models/content_models.dart';
import 'api_service.dart';

/// Teacher-side calls for classes, videos and resources.
/// Wraps ApiService.send, so api_service.dart (shared with Member 1) is never edited.
class TeacherApi {
  TeacherApi(this.api);
  final ApiService api;

  Future<List<TeacherClass>> myClasses() async =>
      (await api.send('GET', '/classes/teacher/me') as List).map((e) => TeacherClass.fromJson(e)).toList();

  // ---------- Videos (Member 4's API) ----------
  Future<List<VideoItem>> myVideos() async =>
      (await api.send('GET', '/videos?mine=true') as List).map((e) => VideoItem.fromJson(e)).toList();

  Future<VideoItem> createVideo({required String title, String description = '', required int topicId,
      int? lessonId, required String storageKey, required int durationSeconds}) async =>
      VideoItem.fromJson(await api.send('POST', '/videos', {
        'title': title,
        if (description.isNotEmpty) 'description': description,
        'topicId': topicId,
        'lessonId': ?lessonId,
        'storageKey': storageKey,
        'durationSeconds': durationSeconds,
      }));

  Future<void> updateVideo(int id, Map<String, dynamic> changes) async => api.send('PATCH', '/videos/$id', changes);
  Future<void> deleteVideo(int id) async => api.send('DELETE', '/videos/$id');

  // ---------- Resources (your C3 API) ----------
  Future<List<ResourceItem>> resources({int? subjectId, int? topicId, ResourceKind? type, String search = '',
      bool mine = false}) async {
    final q = <String, String>{
      if (subjectId != null) 'subjectId': '$subjectId',
      if (topicId != null) 'topicId': '$topicId',
      if (type != null) 'type': type.api,
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (mine) 'mine': 'true',
    };
    final qs = q.isEmpty ? '' : '?${Uri(queryParameters: q).query}';
    return (await api.send('GET', '/resources$qs') as List).map((e) => ResourceItem.fromJson(e)).toList();
  }

  Future<ResourceItem> createResource({required String title, String description = '', required ResourceKind type,
      required int subjectId, int? topicId, required String storageKey, required String fileName,
      bool isDownloadable = true, bool isPublished = true}) async =>
      ResourceItem.fromJson(await api.send('POST', '/resources', {
        'title': title,
        if (description.isNotEmpty) 'description': description,
        'type': type.api,
        'subjectId': subjectId,
        'topicId': ?topicId,
        'storageKey': storageKey,
        'fileName': fileName,
        'isDownloadable': isDownloadable,
        'isPublished': isPublished,
      }));

  Future<void> updateResource(int id, Map<String, dynamic> changes) async => api.send('PATCH', '/resources/$id', changes);
  Future<void> deleteResource(int id) async => api.send('DELETE', '/resources/$id');

  /// Signed link that expires after 1 hour. Ask for a fresh one every time.
  Future<String> resourceFileUrl(int id, {bool download = false}) async =>
      (await api.send('GET', '/resources/$id/file-url${download ? '?download=true' : ''}') as Map)['url'] as String;
}