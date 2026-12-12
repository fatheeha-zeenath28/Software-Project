import 'api_service.dart';

class VideoApi {
  VideoApi(this.api);

  final ApiService api;

  // Get videos by lesson, topic or subject.
  Future<List<Map<String, dynamic>>> list({
    int? lessonId,
    int? topicId,
    int? subjectId,
  }) async {
    final query = <String, String>{
      if (lessonId != null) 'lessonId': '$lessonId',
      if (topicId != null) 'topicId': '$topicId',
      if (subjectId != null) 'subjectId': '$subjectId',
    };

    final path = query.isEmpty
        ? '/videos'
        : '/videos?${Uri(queryParameters: query).query}';

    final data = await api.send('GET', path);

    if (data is! List) {
      throw Exception('Invalid videos response from server.');
    }

    return data
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // Fetch a fresh streaming URL.
  
  Future<String> streamUrl(int videoId) async {
    final data = await api.send(
      'GET',
      '/videos/$videoId/stream-url',
    );

    if (data is! Map || data['url'] == null) {
      throw Exception('Invalid video stream URL response.');
    }

    return data['url'].toString();
  }


  // Send playback progress events.
  Future<Map<String, dynamic>> progress(
    int videoId, {
    required String event,
    required int positionSeconds,
    int? sessionId,
  }) async {
    final body = <String, dynamic>{
      'event': event,
      'positionSeconds': positionSeconds,
      if (sessionId != null) 'sessionId': sessionId,
    };

    final data = await api.send(
      'POST',
      '/videos/$videoId/progress',
      body,
    );

    return Map<String, dynamic>.from(data);
  }

  // Get the current student's progress.
  Future<Map<String, dynamic>?> myProgress(int videoId) async {
    final data = await api.send(
      'GET',
      '/videos/$videoId/progress/me',
    );

    if (data == null) return null;

    return Map<String, dynamic>.from(data);
  }
}
