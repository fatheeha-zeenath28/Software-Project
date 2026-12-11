// Models for Member 2's features: teacher classes, videos, resources, past papers.
// Kept out of models.dart so Member 1 and Member 2 never edit the same file.

int _int(dynamic v) => v is int ? v : int.tryParse('$v') ?? 0;
DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

String formatDuration(int seconds) {
  final m = seconds ~/ 60, s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// One row of GET /classes/teacher/me (a TeacherClass with its classGroup and course).
class TeacherClass {
  final int id;
  final String name;
  final String? schedule, courseTitle, medium;
  final int? examYear;
  TeacherClass({required this.id, required this.name, this.schedule, this.courseTitle, this.medium, this.examYear});

  factory TeacherClass.fromJson(Map<String, dynamic> j) {
    final g = (j['classGroup'] as Map<String, dynamic>?) ?? j;
    final c = g['course'] as Map<String, dynamic>?;
    return TeacherClass(
      id: _int(g['id']), name: g['name'] ?? '', schedule: g['schedule'],
      courseTitle: c?['title'], medium: c?['medium'], examYear: c == null ? null : _int(c['examYear']),
    );
  }
}

class VideoItem {
  final int id, subjectId, topicId, durationSeconds, sizeBytes;
  final int? lessonId;
  final String title;
  final String? description, topicTitle, lessonTitle, subjectName;
  final bool isPublished;
  final DateTime? createdAt;
  VideoItem({required this.id, required this.subjectId, required this.topicId, this.lessonId, required this.title,
      this.description, this.durationSeconds = 0, this.sizeBytes = 0, this.isPublished = true,
      this.topicTitle, this.lessonTitle, this.subjectName, this.createdAt});

  factory VideoItem.fromJson(Map<String, dynamic> j) => VideoItem(
        id: _int(j['id']), subjectId: _int(j['subjectId']), topicId: _int(j['topicId']),
        lessonId: j['lessonId'] == null ? null : _int(j['lessonId']),
        title: j['title'] ?? '', description: j['description'],
        durationSeconds: _int(j['durationSeconds']), sizeBytes: _int(j['sizeBytes']),
        isPublished: j['isPublished'] ?? true,
        topicTitle: j['topic']?['title'], lessonTitle: j['lesson']?['title'], subjectName: j['subject']?['name'],
        createdAt: _date(j['createdAt']),
      );
}

enum ResourceKind { note, supplementary }

extension ResourceKindApi on ResourceKind {
  String get api => this == ResourceKind.note ? 'NOTE' : 'SUPPLEMENTARY';
  String get label => this == ResourceKind.note ? 'Note' : 'Supplementary';
  static ResourceKind parse(String? v) => v == 'SUPPLEMENTARY' ? ResourceKind.supplementary : ResourceKind.note;
}

class ResourceItem {
  final int id, subjectId, sizeBytes, teacherId;
  final int? topicId;
  final String title, fileName, mimeType;
  final String? description, subjectName, topicTitle, teacherName;
  final ResourceKind type;
  final bool isDownloadable, isPublished;
  bool isBookmarked;
  final DateTime? createdAt;
  ResourceItem({required this.id, required this.subjectId, this.topicId, required this.title, this.description,
      required this.type, required this.fileName, required this.mimeType, this.sizeBytes = 0, this.teacherId = 0,
      this.isDownloadable = true, this.isPublished = true, this.isBookmarked = false,
      this.subjectName, this.topicTitle, this.teacherName, this.createdAt});

  bool get isPdf => mimeType == 'application/pdf';
  bool get isImage => mimeType.startsWith('image/');

  factory ResourceItem.fromJson(Map<String, dynamic> j) => ResourceItem(
        id: _int(j['id']), subjectId: _int(j['subjectId']),
        topicId: j['topicId'] == null ? null : _int(j['topicId']),
        title: j['title'] ?? '', description: j['description'],
        type: ResourceKindApi.parse(j['type']), fileName: j['fileName'] ?? '', mimeType: j['mimeType'] ?? '',
        sizeBytes: _int(j['sizeBytes']), teacherId: _int(j['teacherId']),
        isDownloadable: j['isDownloadable'] ?? true, isPublished: j['isPublished'] ?? true,
        isBookmarked: j['isBookmarked'] ?? false,
        subjectName: j['subject']?['name'], topicTitle: j['topic']?['title'], teacherName: j['teacher']?['fullName'],
        createdAt: _date(j['createdAt']),
      );
}

class PastPaperItem {
  final int id, year;
  final String title, paperType, paperPart, medium;
  final bool hasScheme, isDownloadable;
  final List<String> topicTitles;
  PastPaperItem({required this.id, required this.year, required this.title, required this.paperType,
      required this.paperPart, required this.medium, this.hasScheme = false, this.isDownloadable = true,
      this.topicTitles = const []});

  bool get isModelPaper => paperType == 'MODEL_PAPER';
  String get partLabel => switch (paperPart) { 'PAPER_I' => 'Paper I', 'PAPER_II' => 'Paper II', _ => 'Full paper' };
  String get typeLabel => isModelPaper ? 'Model paper' : 'Past paper';

  factory PastPaperItem.fromJson(Map<String, dynamic> j) => PastPaperItem(
        id: _int(j['id']), year: _int(j['year']), title: j['title'] ?? '',
        paperType: j['paperType'] ?? 'PAST_PAPER', paperPart: j['paperPart'] ?? 'FULL', medium: j['medium'] ?? '',
        // Member 3 may send schemeKey or hasScheme. Agree on one; this accepts both.
        hasScheme: j['hasScheme'] == true || j['schemeKey'] != null,
        isDownloadable: j['isDownloadable'] ?? true,
        topicTitles: ((j['topics'] as List?) ?? [])
            .map((t) => (t['topic']?['title'] ?? t['title'] ?? '') as String)
            .where((t) => t.isNotEmpty).toList(),
      );
}

class ActivityItem {
  final int id;
  final int? refId;
  final String type, title;
  final DateTime? createdAt;
  ActivityItem({required this.id, this.refId, required this.type, required this.title, this.createdAt});
  factory ActivityItem.fromJson(Map<String, dynamic> j) => ActivityItem(
        id: _int(j['id']), refId: j['refId'] == null ? null : _int(j['refId']),
        type: j['type'] ?? '', title: j['title'] ?? '', createdAt: _date(j['createdAt']),
      );
}