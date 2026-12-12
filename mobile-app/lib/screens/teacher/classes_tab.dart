import 'package:flutter/material.dart';
import '../../models/content_models.dart';
import '../../services/api_service.dart';
import '../../services/link_opener.dart';
import '../../services/teacher_api.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';

class ClassesTab extends StatefulWidget {
  const ClassesTab({super.key, required this.api});
  final ApiService api;
  @override
  State<ClassesTab> createState() => _ClassesTabState();
}

class _ClassesTabState extends State<ClassesTab> {
  late Future<List<TeacherClass>> _future = TeacherApi(widget.api).myClasses();
  void _reload() => setState(() => _future = TeacherApi(widget.api).myClasses());

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: FutureBuilder<List<TeacherClass>>(
        future: _future,
        builder: (context, snap) {
          final children = <Widget>[
            const Text('My Classes', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
          ];
          if (snap.connectionState != ConnectionState.done) {
            children.add(const Center(child: CircularProgressIndicator()));
          } else if (snap.hasError) {
            children.addAll([
              Text(friendlyError(snap.error!), style: const TextStyle(color: AppColors.danger)),
              TextButton(onPressed: _reload, child: const Text('Retry')),
            ]);
          } else if (snap.data!.isEmpty) {
            children.add(const Text('You are not assigned to any class yet. Ask the admin to assign you.',
                style: TextStyle(color: AppColors.textMuted)));
          } else {
            for (final c in snap.data!) {
              children.add(Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlowCard(
                  child: Row(children: [
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(gradient: AppColors.accentGradient, borderRadius: BorderRadius.circular(14)),
                      child: const Icon(Icons.groups_rounded, color: Colors.black),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                        if (c.courseTitle != null)
                          Text('${c.courseTitle}${c.examYear != null ? ' · ${c.examYear}' : ''}',
                              style: const TextStyle(color: AppColors.amber, fontSize: 12)),
                        if (c.schedule != null)
                          Text(c.schedule!, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      ]),
                    ),
                    if (c.medium != null) Text(c.medium!, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                  ]),
                ),
              ));
            }
          }
          return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: children);
        },
      ),
    );
  }
}