import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/coming_soon_card.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/switch_role_button.dart';
import 'classes_tab.dart';
import 'dashboard_tab.dart';
import 'lesson_list_screen.dart';
import 'teacher_widgets.dart';

/// Teacher app: Dashboard · Classes · Content · Exams (Coming soon) · Profile.
class TeacherShell extends StatefulWidget {
  const TeacherShell({super.key, required this.api, this.initialTab = 0});
  final ApiService api;
  final int initialTab;
  @override
  State<TeacherShell> createState() => _TeacherShellState();
}

class _TeacherShellState extends State<TeacherShell> {
  late int _tab = widget.initialTab;

  void _go(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardTab(api: widget.api, onOpenTab: _go),
      ClassesTab(api: widget.api),
      // C4 replaces this with ContentLibraryScreen(api: widget.api).
      LessonListScreen(api: widget.api),
      const _ExamsTab(),
      _ProfileTab(api: widget.api),
    ];
    return Scaffold(
      extendBody: true,
      body: SafeArea(bottom: false, child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: TeacherBottomNav(currentIndex: _tab, onTap: _go),
    );
  }
}

class _ExamsTab extends StatelessWidget {
  const _ExamsTab();
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: const [
        Text('Exams', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        SizedBox(height: 16),
        ComingSoonCard(title: 'Create Quiz', description: 'Build MCQ quizzes for your classes – Sprint 3', icon: Icons.quiz_outlined),
        SizedBox(height: 12),
        ComingSoonCard(title: 'Mark Answers', description: 'Mark structured and essay answers – Sprint 3', icon: Icons.fact_check_outlined),
      ]);
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({required this.api});
  final ApiService api;
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: [
        const Text('Profile', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        GlowCard(
          child: Row(children: [
            const CircleAvatar(radius: 28, backgroundColor: AppColors.orange, child: Icon(Icons.person, color: Colors.black, size: 30)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Teacher', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                Text('A/L ICT Teacher · user #${api.userId}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        GlowCard(
          child: Row(children: [
            const Expanded(child: Text('Switch role')),
            SwitchRoleButton(api: api),
          ]),
        ),
      ]);
}