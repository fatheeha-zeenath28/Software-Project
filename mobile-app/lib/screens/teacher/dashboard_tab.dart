import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../services/teacher_api.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/hero_banner.dart';
import '../../widgets/section_header.dart';
import '../../widgets/stat_card.dart';
import 'lesson_form_screen.dart';
import 'my_videos_screen.dart';
import 'video_upload_screen.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key, required this.api, required this.onOpenTab});
  final ApiService api;
  final ValueChanged<int> onOpenTab;
  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  late final _teacher = TeacherApi(widget.api);
  late Future<List<int?>> _counts = _load();

  /// One failing call shows "–" on its card instead of breaking the whole dashboard.
  Future<List<int?>> _load() {
    Future<int?> count(Future<List<dynamic>> f) => f.then<int?>((l) => l.length).catchError((_) => null);
    return Future.wait([
      count(_teacher.myClasses()),
      count(widget.api.getMyLessons()),
      count(_teacher.myVideos()),
      count(_teacher.resources(mine: true)),
    ]);
  }

  void _reload() => setState(() => _counts = _load());

  Future<void> _open(Widget screen) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => screen));
    if (changed == true) _reload();
  }

  void _comingSoon(String what) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text('$what is coming soon')));

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: [
        Text(greeting, style: const TextStyle(color: AppColors.textMuted)),
        const Text('Welcome back, Teacher', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        const HeroBanner(title: 'Teach. ', secondTitle: 'Inspire.', subtitle: 'Upload lessons, videos and notes for your A/L ICT students'),
        const SizedBox(height: 20),
        FutureBuilder<List<int?>>(
          future: _counts,
          builder: (context, snap) {
            String v(int i) => snap.hasData ? (snap.data![i]?.toString() ?? '–') : '…';
            final cards = [
              (Icons.groups_rounded, v(0), 'My classes', 1),
              (Icons.menu_book_rounded, v(1), 'My lessons', 2),
              (Icons.play_circle_outline, v(2), 'My videos', 2),
              (Icons.description_outlined, v(3), 'My resources', 2),
            ];
            return GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.15,
              children: [
                for (final c in cards)
                  GestureDetector(
                    // Until the Content Library (C4), "My videos" opens the My Videos screen directly.
                    onTap: () => c.$3 == 'My videos' ? _open(MyVideosScreen(api: widget.api)) : widget.onOpenTab(c.$4),
                    child: StatCard(icon: c.$1, value: c.$2, label: c.$3),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Quick Actions'),
        const SizedBox(height: 8),
        _action(Icons.menu_book_rounded, 'Upload Lesson', 'Add a lesson to a syllabus topic',
            () => _open(LessonFormScreen(api: widget.api))),
        _action(Icons.video_call_rounded, 'Upload Video', 'MP4, WebM or MOV up to 500 MB',
            () => _open(VideoUploadScreen(api: widget.api))),
        _action(Icons.upload_file_rounded, 'Upload Resource', 'PDF notes and supplementary files up to 25 MB',
            () => _comingSoon('Upload Resource')), // C4 opens ResourceUploadScreen here
        _action(Icons.quiz_outlined, 'Create Quiz', 'Coming soon – Sprint 3', () => _comingSoon('Create Quiz'), soon: true),
        _action(Icons.fact_check_outlined, 'Mark Answers', 'Coming soon – Sprint 3', () => _comingSoon('Mark Answers'), soon: true),
      ]),
    );
  }

  Widget _action(IconData icon, String title, String subtitle, VoidCallback onTap, {bool soon = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Opacity(
          opacity: soon ? 0.55 : 1,
          child: GlowCard(
            onTap: onTap,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              Icon(icon, color: AppColors.amber, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ]),
              ),
              Icon(soon ? Icons.lock_clock_outlined : Icons.chevron_right, color: AppColors.orange),
            ]),
          ),
        ),
      );
}