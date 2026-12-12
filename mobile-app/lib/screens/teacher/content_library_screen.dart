import 'package:flutter/material.dart';
import '../../models/content_models.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/link_opener.dart';
import '../../services/teacher_api.dart';
import '../../theme/app_colors.dart';
import '../../widgets/filter_chips.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/hero_banner.dart';
import '../../widgets/stat_card.dart';
import 'lesson_form_screen.dart';
import 'my_videos_screen.dart';
import 'resource_upload_screen.dart';
import 'teacher_widgets.dart';
import 'video_upload_screen.dart';

/// AILP-100: everything the teacher has uploaded, in one place.
class ContentLibraryScreen extends StatefulWidget {
  const ContentLibraryScreen({super.key, required this.api});
  final ApiService api;
  @override
  State<ContentLibraryScreen> createState() => _ContentLibraryScreenState();
}

class _Library {
  final List<ResourceItem> resources;
  final List<VideoItem> videos;
  final List<Lesson> lessons;
  _Library(this.resources, this.videos, this.lessons);
}

class _ContentLibraryScreenState extends State<ContentLibraryScreen> {
  static const _chips = ['All', 'Notes', 'Videos', 'Lessons'];
  late final _teacher = TeacherApi(widget.api);
  late Future<_Library> _future = _load();
  String _chip = 'All';
  String _search = '';

  Future<_Library> _load() async {
    final r = await Future.wait<Object>([
      _teacher.resources(mine: true),
      _teacher.myVideos(),
      widget.api.getMyLessons(),
    ]);
    return _Library(r[0] as List<ResourceItem>, r[1] as List<VideoItem>, r[2] as List<Lesson>);
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _open(Widget screen) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => screen));
    if (ok == true) _reload();
  }

  void _uploadSheet() => showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.surface,
        builder: (ctx) {
          Widget item(IconData icon, String title, String sub, Widget screen) => ListTile(
                leading: Icon(icon, color: AppColors.amber),
                title: Text(title),
                subtitle: Text(sub, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  _open(screen);
                },
              );
          return SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Padding(padding: EdgeInsets.all(16), child: Text('Upload Content', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
              item(Icons.picture_as_pdf, 'Note PDF', 'Lecture notes, max 25 MB', ResourceUploadScreen(api: widget.api)),
              item(Icons.attach_file, 'Supplementary', 'PDF, Word, PowerPoint or image',
                  ResourceUploadScreen(api: widget.api, initialType: ResourceKind.supplementary)),
              item(Icons.movie_outlined, 'Video', 'MP4, WebM or MOV, max 500 MB', VideoUploadScreen(api: widget.api)),
              const SizedBox(height: 8),
            ]),
          );
        },
      );

  bool _matches(String title) => _search.isEmpty || title.toLowerCase().contains(_search.toLowerCase());

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: FutureBuilder<_Library>(
        future: _future,
        builder: (context, snap) {
          final lib = snap.data;
          final subjects = lib == null
              ? 0
              : {...lib.resources.map((r) => r.subjectId), ...lib.videos.map((v) => v.subjectId), ...lib.lessons.map((l) => l.subjectId)}.length;
          final files = lib == null ? 0 : lib.resources.length + lib.videos.length;

          final items = <Widget>[];
          if (lib != null) {
            if (_chip == 'All' || _chip == 'Notes') {
              for (final r in lib.resources.where((r) => _matches(r.title))) {
                items.add(_ResourceCard(resource: r, api: widget.api, onChanged: _reload, onEdit: () => _open(ResourceUploadScreen(api: widget.api, existing: r))));
              }
            }
            if (_chip == 'All' || _chip == 'Videos') {
              for (final v in lib.videos.where((v) => _matches(v.title))) {
                items.add(VideoCard(video: v, api: widget.api, onChanged: _reload));
              }
            }
            if (_chip == 'All' || _chip == 'Lessons') {
              for (final l in lib.lessons.where((l) => _matches(l.title))) {
                items.add(_LessonCard(lesson: l, api: widget.api, onChanged: _reload, onEdit: () => _open(LessonFormScreen(api: widget.api, lesson: l))));
              }
            }
          }

          return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: [
            const HeroBanner(title: 'Content ', secondTitle: 'Library', subtitle: 'Your notes, videos and lessons'),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: StatCard(icon: Icons.folder_open, value: lib == null ? '…' : '$files', label: 'Files')),
              const SizedBox(width: 12),
              Expanded(child: StatCard(icon: Icons.school_outlined, value: lib == null ? '…' : '$subjects', label: 'Subjects')),
            ]),
            const SizedBox(height: 16),
            GradientButton(key: const Key('uploadContent'), label: 'Upload Content', icon: Icons.add, onPressed: _uploadSheet),
            const SizedBox(height: 16),
            TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search your content'),
              onChanged: (v) => setState(() => _search = v.trim()),
            ),
            const SizedBox(height: 12),
            FilterChips(options: _chips, selected: _chip, onSelected: (c) => setState(() => _chip = c)),
            const SizedBox(height: 16),
            if (snap.connectionState != ConnectionState.done)
              const Center(child: CircularProgressIndicator())
            else if (snap.hasError)
              Column(children: [
                Text(friendlyError(snap.error!), style: const TextStyle(color: AppColors.danger)),
                TextButton(onPressed: _reload, child: const Text('Retry')),
              ])
            else if (items.isEmpty)
              const Center(child: Text('Nothing here yet. Tap "Upload Content".', style: TextStyle(color: AppColors.textMuted)))
            else
              ...items,
          ]);
        },
      ),
    );
  }
}

class _ResourceCard extends StatelessWidget {
  const _ResourceCard({required this.resource, required this.api, required this.onChanged, required this.onEdit});
  final ResourceItem resource;
  final ApiService api;
  final VoidCallback onChanged, onEdit;

  @override
  Widget build(BuildContext context) {
    final teacher = TeacherApi(api);
    final r = resource;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlowCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(resourceIcon(r), color: AppColors.amber, size: 34),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${r.type.label} · ${r.topicTitle ?? r.subjectName ?? ''} · ${formatBytes(r.sizeBytes)}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ]),
            ),
            Pill(r.isPublished ? 'Public' : 'Private', color: r.isPublished ? AppColors.success : AppColors.textMuted),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (v) async {
                if (v == 'edit') return onEdit();
                if (!await confirmDelete(context, '"${r.title}"')) return;
                if (!context.mounted) return;
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await teacher.deleteResource(r.id);
                  onChanged();
                } catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text(friendlyError(e))));
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            OutlinedButton.icon(
              onPressed: () => openSignedLink(context, () => teacher.resourceFileUrl(r.id)),
              icon: const Icon(Icons.visibility_outlined, size: 18),
              label: const Text('Preview'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => openSignedLink(context, () => teacher.resourceFileUrl(r.id, download: true)),
              icon: const Icon(Icons.download_outlined, size: 18),
              label: const Text('Download'),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.lesson, required this.api, required this.onChanged, required this.onEdit});
  final Lesson lesson;
  final ApiService api;
  final VoidCallback onChanged, onEdit;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GlowCard(
          onTap: onEdit,
          child: Row(children: [
            const Icon(Icons.menu_book_rounded, color: AppColors.amber, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(lesson.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('Lesson · ${lesson.subjectCode ?? ''} · ${lesson.topicTitle ?? ''}',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ]),
            ),
            Pill(lesson.isPublished ? 'Public' : 'Private', color: lesson.isPublished ? AppColors.success : AppColors.textMuted),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (v) async {
                if (v == 'edit') return onEdit();
                if (!await confirmDelete(context, 'lesson "${lesson.title}"')) return;
                if (!context.mounted) return;
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await api.deleteLesson(lesson.id);
                  onChanged();
                } catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text(friendlyError(e))));
                }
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