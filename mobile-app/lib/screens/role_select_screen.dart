import 'package:flutter/material.dart';
import '../config.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../widgets/gradient_button.dart';

import 'student/subjects_screen.dart';
import 'teacher/teacher_home_screen.dart';

class RoleSelectScreen extends StatefulWidget {
  const RoleSelectScreen({super.key, required this.api});

  final ApiService api;

  @override
  State<RoleSelectScreen> createState() => _RoleSelectScreenState();
}

class _RoleSelectScreenState extends State<RoleSelectScreen> {
  bool isStudent = true;

  void _continue() {
    widget.api.userId = isStudent
        ? AppConfig.studentUserId
        : AppConfig.teacherUserId;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => isStudent
            ? SubjectsScreen(api: widget.api)
            : TeacherHomeScreen(api: widget.api),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.school_rounded,
                size: 76,
                color: AppColors.orange,
              ),
              const SizedBox(height: 12),
              const Text(
                'ICTify',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              const Text(
                'Digital Learning Platform',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Learn • Practice • Excel',
                style: TextStyle(
                  color: AppColors.amber,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 42),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: AppColors.orange.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    _roleOption(
                      label: 'Student',
                      icon: Icons.school_outlined,
                      selected: isStudent,
                      onTap: () => setState(() => isStudent = true),
                    ),
                    _roleOption(
                      label: 'Teacher',
                      icon: Icons.person_outline_rounded,
                      selected: !isStudent,
                      onTap: () => setState(() => isStudent = false),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              GradientButton(
                label: 'Continue as ${isStudent ? 'Student' : 'Teacher'}',
                icon: Icons.arrow_forward_rounded,
                onPressed: _continue,
              ),
              const SizedBox(height: 20),
              const Text(
                'Choose your role to continue learning.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleOption({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        key: Key(
          label == 'Student' ? 'studentButton' : 'teacherButton',
        ),
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: selected ? AppColors.orange : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 19,
                color: selected ? Colors.black : AppColors.textMuted,
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.black : AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
