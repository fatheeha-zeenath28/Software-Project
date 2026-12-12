import '../models/content_models.dart';
import 'api_service.dart';

/// Student-side past paper calls (Member 3's C3 API).
class PastPaperApi {
  PastPaperApi(this.api);
  final ApiService api;

  Future<List<int>> years() async =>
      (await api.send('GET', '/past-papers/years') as List).map((e) => e is int ? e : int.parse('$e')).toList();

  Future<List<PastPaperItem>> list({int? year, String? paperType, int? topicId, int? subjectId, String search = ''}) async {
    final q = <String, String>{
      if (year != null) 'year': '$year',
      'paperType': ?paperType,
      if (topicId != null) 'topicId': '$topicId',
      if (subjectId != null) 'subjectId': '$subjectId',
      if (search.trim().isNotEmpty) 'search': search.trim(),
    };
    final qs = q.isEmpty ? '' : '?${Uri(queryParameters: q).query}';
    return (await api.send('GET', '/past-papers$qs') as List).map((e) => PastPaperItem.fromJson(e)).toList();
  }

  /// part = 'paper' or 'scheme'. The backend logs PAST_PAPER_VIEW or PAST_PAPER_DOWNLOAD.
  Future<String> fileUrl(int id, {String part = 'paper', bool download = false}) async =>
      (await api.send('GET', '/past-papers/$id/file-url?part=$part${download ? '&download=true' : ''}') as Map)['url']
          as String;

  Future<List<ActivityItem>> recentlyViewed({int limit = 5}) async =>
      (await api.send('GET', '/activity/me?type=PAST_PAPER_VIEW&limit=$limit') as List)
          .map((e) => ActivityItem.fromJson(e)).toList();
}