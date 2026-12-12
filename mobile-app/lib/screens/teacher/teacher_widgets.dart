import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../models/content_models.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';

/// Bottom nav for the teacher. Same look as Member 1's GlowBottomNav, which has student labels built in.
class TeacherBottomNav extends StatelessWidget {
  const TeacherBottomNav({super.key, required this.currentIndex, required this.onTap});
  final int currentIndex;
  final ValueChanged<int> onTap;

  static const items = <(IconData, String)>[
    (Icons.dashboard_rounded, 'Dashboard'),
    (Icons.groups_rounded, 'Classes'),
    (Icons.video_library_rounded, 'Content'),
    (Icons.assignment_outlined, 'Exams'),
    (Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.orange.withValues(alpha: 0.5)),
          boxShadow: [BoxShadow(color: AppColors.orange.withValues(alpha: 0.18), blurRadius: 18)],
        ),
        child: Row(children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: InkWell(
                key: Key('teacherNav$i'),
                onTap: () => onTap(i),
                borderRadius: BorderRadius.circular(20),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(items[i].$1, size: 22, color: i == currentIndex ? AppColors.orange : AppColors.textMuted),
                  const SizedBox(height: 4),
                  Text(items[i].$2,
                      style: TextStyle(
                        fontSize: 9,
                        color: i == currentIndex ? AppColors.amber : AppColors.textMuted,
                        fontWeight: i == currentIndex ? FontWeight.w600 : FontWeight.normal,
                      )),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Orange progress bar with a percentage, used by every upload form.
class UploadProgressBar extends StatelessWidget {
  const UploadProgressBar({super.key, required this.progress, this.label = 'Uploading'});
  final double progress;
  final String label;

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).clamp(0, 100).toStringAsFixed(0);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(progress >= 1 ? 'Saving…' : '$label… $pct%', style: const TextStyle(color: AppColors.amber, fontSize: 12)),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: progress,
          minHeight: 8,
          color: AppColors.orange,
          backgroundColor: AppColors.surfaceHigh,
        ),
      ),
    ]);
  }
}

/// Small pill badge, e.g. Public / Private.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = AppColors.success});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.6)),
        ),
        child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
      );
}

/// A file chosen in a form, shown as a card with a change button.
class PickedFileCard extends StatelessWidget {
  const PickedFileCard({super.key, required this.icon, required this.name, this.subtitle, required this.onPick});
  final IconData icon;
  final String? name;
  final String? subtitle;
  final VoidCallback? onPick;
  @override
  Widget build(BuildContext context) => GlowCard(
        onTap: onPick,
        child: Row(children: [
          Icon(icon, color: AppColors.amber, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name ?? 'Tap to choose a file',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
              if (subtitle != null) Text(subtitle!, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ]),
          ),
          const Icon(Icons.upload_file, color: AppColors.orange),
        ]),
      );
}

Future<bool> confirmDelete(BuildContext context, String what) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Delete $what?'),
        content: const Text('This also removes the file from storage. It cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ??
    false;

/// A topic in the Subject → Topic → Lesson picker, with the lessons directly under it.
class TopicWithLessons {
  final TopicOption option;
  final List<LessonSummary> lessons;
  TopicWithLessons(this.option, this.lessons);
}

List<TopicWithLessons> flattenWithLessons(List<TopicNode> nodes, [String prefix = '']) {
  final out = <TopicWithLessons>[];
  for (final n in nodes) {
    final label = prefix.isEmpty ? n.title : '$prefix › ${n.title}';
    out.add(TopicWithLessons(TopicOption(n.id, label), n.lessons));
    out.addAll(flattenWithLessons(n.children, label));
  }
  return out;
}

IconData resourceIcon(ResourceItem r) =>
    r.isPdf ? Icons.picture_as_pdf : r.isImage ? Icons.image_outlined : Icons.description_outlined;