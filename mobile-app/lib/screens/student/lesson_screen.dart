import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/video_api.dart';
import 'video_player_screen.dart';

class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.api, required this.lessonId});

  final ApiService api;
  final int lessonId;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late final VideoApi videoApi;
  late Future<List<Map<String, dynamic>>> videosFuture;

  @override
  void initState() {
    super.initState();
    videoApi = VideoApi(widget.api);
    videosFuture = videoApi.list(lessonId: widget.lessonId);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Lesson')),
      body: FutureBuilder<LessonDetail>(
        future: widget.api.getLesson(widget.lessonId),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(child: Text('${snap.error}'));
          }

          final lesson = snap.data!;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(lesson.title, style: t.headlineSmall),
              Text(
                '${lesson.subjectName} › ${lesson.topicTitle}',
                style: t.bodySmall,
              ),
              Text('By ${lesson.teacherName}', style: t.bodySmall),
              const Divider(height: 32),
              Text(
                lesson.description ?? 'No description yet.',
                style: t.bodyLarge,
              ),
              const SizedBox(height: 24),

              Text('Lesson Videos', style: t.titleLarge),
              const SizedBox(height: 12),

              FutureBuilder<List<Map<String, dynamic>>>(
                future: videosFuture,
                builder: (context, videoSnap) {
                  if (videoSnap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (videoSnap.hasError) {
                    return Text('Unable to load videos: ${videoSnap.error}');
                  }

                  final videos = videoSnap.data ?? [];

                  if (videos.isEmpty) {
                    return const Card(
                      child: ListTile(
                        leading: Icon(Icons.ondemand_video),
                        title: Text('No videos available yet'),
                      ),
                    );
                  }

                  return Column(
                    children: videos.map((video) {
                      final id = video['id'] as int;
                      final title =
                          video['title']?.toString() ?? 'Untitled video';
                      final duration = video['durationSeconds'] as int? ?? 0;

                      final progress =
                          video['myProgress'] as Map<String, dynamic>?;

                      final completion =
                          progress?['completionPercent'] as num? ?? 0;

                      final completed = progress?['completedAt'] != null;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.play_arrow),
                          ),
                          title: Text(title),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${(duration / 60).ceil()} min'),
                              const SizedBox(height: 6),
                              LinearProgressIndicator(
                                value: (completion / 100)
                                    .clamp(0.0, 1.0)
                                    .toDouble(),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                completed
                                    ? 'Completed'
                                    : '${completion.toStringAsFixed(0)}% completed',
                              ),
                            ],
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => VideoPlayerScreen(
                                  videoApi: videoApi,
                                  videoId: id,
                                  title: title,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
