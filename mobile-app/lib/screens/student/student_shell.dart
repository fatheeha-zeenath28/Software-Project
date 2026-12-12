import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../widgets/glow_bottom_nav.dart';
import 'subjects_screen.dart';
import 'dashboard_screen.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({super.key, required this.api});

  final ApiService api;

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _currentIndex = 0;

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(api: widget.api),
      SubjectsScreen(api: widget.api),
      const _ComingSoonPage(
        title: 'Exams',
        subtitle: 'Exams and assessments will be available soon.',
        icon: Icons.assignment_outlined,
      ),
      const _ComingSoonPage(
        title: 'Forum',
        subtitle: 'Connect and discuss with other students.',
        icon: Icons.forum_outlined,
      ),
      const _ComingSoonPage(
        title: 'Profile',
        subtitle: 'Your student profile will be available soon.',
        icon: Icons.person_outline_rounded,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: GlowBottomNav(
        currentIndex: _currentIndex,
        onTap: _selectTab,
      ),
    );
  }
}

class _ComingSoonPage extends StatelessWidget {
  const _ComingSoonPage({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56),
              const SizedBox(height: 16),
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(subtitle, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
