import 'package:flutter/material.dart';
import '../../models/content_models.dart';
import '../../services/api_service.dart';
import '../../services/link_opener.dart';
import '../../services/teacher_api.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import 'teacher_widgets.dart';
import 'video_upload_screen.dart';

/// AILP-94: the teacher's own videos with edit and delete.
class MyVideosScreen extends StatefulWidget {
  const MyVideosScreen({super.key, required this.api});
  final ApiService api;
  @override
  State<MyVideosScreen> createState() => _MyVideosScreenState();
}

class _MyVideosScreenState extends State<MyVideosScreen> {
  late final _teacher = TeacherApi(widget.api);
  late Future<List<VideoItem>> _future = _teacher.myVideos();
  void _reload() => setState(() => _future = _teacher.myVideos());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Videos')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.orange,
        foregroundColor: Colors.black,
        onPressed: () async {
          final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => VideoUploadScreen(api: widget.api)));
          if (ok == true) _reload();
        },
        icon: const Icon(Icons.add),
        label: const Text('Upload video'),
      ),
      body: FutureBuilder<List<VideoItem>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) return Center(child: Text(friendlyError(snap.error!)));
          final videos = snap.data!;
          if (videos.isEmpty) return const Center(child: Text('No videos yet. Tap "Upload video".'));
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [for (final v in videos) VideoCard(video: v, api: widget.api, onChanged: _reload)],
            ),
          );
        },
      ),
    );
  }
}

/// Card used in My Videos and in the Content Library.
class VideoCard extends StatelessWidget {
  const VideoCard({super.key, required this.video, required this.api, required this.onChanged});
  final VideoItem video;
  final ApiService api;
  final VoidCallback onChanged;

  Future<void> _delete(BuildContext context) async {
    if (!await confirmDelete(context, 'video "${video.title}"')) return;
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await TeacherApi(api).deleteVideo(video.id);
      onChanged();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(e))));
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GlowCard(
          onTap: () => openSignedLink(context, () async =>
              (await api.send('GET', '/videos/${video.id}/stream-url') as Map)['url'] as String),
          child: Row(children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.play_circle_fill, color: AppColors.orange, size: 32),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(video.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text([video.topicTitle, video.lessonTitle].whereType<String>().join(' · '),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                const SizedBox(height: 4),
                               Row(children: [
                  Pill(video.isPublished ? 'Public' : 'Private', color: video.isPublished ? AppColors.success : AppColors.textMuted),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text('${formatDuration(video.durationSeconds)} · ${formatBytes(video.sizeBytes)}',
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                  ),
                ]),
              ]),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (v) async {
                if (v == 'delete') return _delete(context);
                final changed = await showEditVideoSheet(context, api, video);
                if (changed) onChanged();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ]),
        ),
      );
}

/// Edit title, description and Public/Private. Returns true if saved.
Future<bool> showEditVideoSheet(BuildContext context, ApiService api, VideoItem video) async {
  final title = TextEditingController(text: video.title);
  final description = TextEditingController(text: video.description ?? '');
  var published = video.isPublished;
  String? error;
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Edit video', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
          const SizedBox(height: 12),
          TextField(controller: description, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Public (visible to students)'),
            value: published,
            onChanged: (v) => setSheet(() => published = v),
          ),
          if (error != null) Text(error!, style: const TextStyle(color: AppColors.danger)),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () async {
              if (title.text.trim().isEmpty) {
                setSheet(() => error = 'Title is required');
                return;
              }
              try {
                await TeacherApi(api).updateVideo(video.id, {
                  'title': title.text.trim(),
                  'description': description.text.trim(),
                  'isPublished': published,
                });
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                setSheet(() => error = friendlyError(e));
              }
            },
            child: const Text('Save'),
          ),
        ]),
      ),
    ),
  );
  // Controllers aren't disposed here: the sheet still uses them during its closing animation.
  return saved == true;
}