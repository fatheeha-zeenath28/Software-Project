import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../theme/app_colors.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.api});

  final ApiService api;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<Map<String, dynamic>?> _continueFuture;
  late Future<List<Map<String, dynamic>>> _activityFuture;

  // Temporary demo data
  static const String studentName = 'Nethmini Perera';
  static const String schoolName = 'Royal College';
  static const String studentClass = 'A/L ICT 2026';

  static const int overallScore = 862;
  static const int overallScoreMax = 1000;
  static const int rank = 12;
  static const int streak = 7;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  void _loadDashboard() {
    _continueFuture = widget.api.getContinueLearning();
    _activityFuture = widget.api.getRecentActivity(limit: 5);
  }

  Future<void> _refresh() async {
    setState(_loadDashboard);
    await Future.wait([
      _continueFuture,
      _activityFuture,
    ]);
  }

  String _continueTitle(Map<String, dynamic>? data) {
    if (data == null) return 'Web Technologies';

    final lesson = data['lesson'];

    if (lesson is Map && lesson['title'] != null) {
      return lesson['title'].toString();
    }

    return data['title']?.toString() ?? 'Web Technologies';
  }

  String _continueSubtitle(Map<String, dynamic>? data) {
    if (data == null) return 'HTML & CSS - Lesson 5';

    final topic = data['topic'];

    if (topic is Map && topic['title'] != null) {
      return topic['title'].toString();
    }

    return 'HTML & CSS - Lesson 5';
  }

  String _activityTitle(Map<String, dynamic> item) {
    return item['title']?.toString() ??
        item['description']?.toString() ??
        item['action']?.toString() ??
        'Completed a learning activity';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.orange,
          backgroundColor: const Color(0xFF24160D),
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 92),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHero(),
                const SizedBox(height: 7),
                _buildStats(),
                const SizedBox(height: 7),
                _buildAiTutor(),
                const SizedBox(height: 7),
                _buildContinueLearning(),
                const SizedBox(height: 7),
                _buildExamAndQuiz(),
                const SizedBox(height: 7),
                _buildRecommendedAndProgress(),
                const SizedBox(height: 7),
                _buildRecentActivity(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // HERO SECTION

  
  Widget _buildHero() {
    return SizedBox(
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Full hero background image
          Positioned.fill(
            child: Image.asset(
              'assets/images/dashboard_bg.jpeg',
              fit: BoxFit.cover,
              alignment: const Alignment(0.55, 0.45),
            ),
          ),

          // Gradient overlay for readable text
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.black.withValues(alpha: 0.48),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.12),
                  ],
                ),
              ),
            ),
          ),

          // Existing dashboard content
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 38, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.amber,
                      size: 43,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ICTify',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              shadows: [
                                Shadow(
                                  color: Colors.black87,
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'Digital Learning Platform',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              shadows: [
                                Shadow(
                                  color: Colors.black87,
                                  blurRadius: 7,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    _heroIcon(Icons.search_rounded),
                    const SizedBox(width: 7),
                    _heroIcon(
                      Icons.notifications_none_rounded,
                      hasNotification: true,
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                const Text(
                  'Hello,',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    shadows: [
                      Shadow(color: Colors.black, blurRadius: 7),
                    ],
                  ),
                ),

                const SizedBox(height: 2),

                Row(
                  children: [
                    Flexible(
                      child: Text(
                        studentName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          shadows: [
                            Shadow(color: Colors.black, blurRadius: 9),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.workspace_premium_rounded,
                      color: AppColors.amber,
                      size: 18,
                    ),
                  ],
                ),

                const SizedBox(height: 4),

                const Text(
                  'Keep going! Your hard work\nis paying off. ✨',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    height: 1.3,
                    shadows: [
                      Shadow(color: Colors.black, blurRadius: 8),
                    ],
                  ),
                ),

                const SizedBox(height: 11),

                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 112,
                      child: _profileTag(
                        Icons.school_rounded,
                        'Class',
                        studentClass,
                      ),
                    ),
                    const SizedBox(width: 7),
                    SizedBox(
                      width: 112,
                      child: _profileTag(
                        Icons.account_balance_rounded,
                        'School',
                        schoolName,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _heroIcon(
    IconData icon, {
    bool hasNotification = false,
  }) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: const Color(0xE51A100A),
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.amber.withValues(alpha: 0.7),
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 21,
          ),
          if (hasNotification)
            Positioned(
              right: 4,
              top: 4,
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  color: Colors.redAccent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _profileTag(
    IconData icon,
    String label,
    String value,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: const Color(0xE91A100A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.amber.withValues(alpha: 0.82),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.16),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: AppColors.amber,
            size: 17,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 9,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // STATISTICS

  Widget _buildStats() {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            Icons.emoji_events_rounded,
            '$overallScore',
            '/$overallScoreMax',
            'Overall Score',
            '+12',
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _statCard(
            Icons.workspace_premium_rounded,
            '#$rank',
            '/245',
            'Your Rank',
            '+3',
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _statCard(
            Icons.local_fire_department_rounded,
            '$streak',
            'Days',
            'Learning Streak',
            '',
          ),
        ),
      ],
    );
  }

  Widget _statCard(
    IconData icon,
    String value,
    String suffix,
    String label,
    String change,
  ) {
    return Container(
      constraints: const BoxConstraints(
        minHeight: 62,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 4,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF34200D), Color(0xFF1C1109)],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.amber.withValues(alpha: 0.88),
          width: 1.15,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.24),
            blurRadius: 12,
            spreadRadius: 0.5,
          ),
          BoxShadow(
            color: AppColors.amber.withValues(alpha: 0.08),
            blurRadius: 3,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: AppColors.amber,
                size: 19,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      Text(
                        value,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        suffix,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          if (change.isNotEmpty)
            Text(
              '↑ $change',
              style: const TextStyle(
                color: AppColors.success,
                fontSize: 8,
              ),
            ),

          const SizedBox(height: 3),

          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  // AI TUTOR

  Widget _buildAiTutor() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: _cardDecoration(radius: 17),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF3A260F),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.amber.withValues(alpha: 0.4),
              ),
            ),
            child: const Icon(
              Icons.smart_toy_rounded,
              color: AppColors.amber,
              size: 24,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Tutor',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Your personal A/L ICT learning assistant',
                  maxLines: 2,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _gradientPill('Ask Now  ›'),
        ],
      ),
    );
  }

  // CONTINUE LEARNING

  Widget _buildContinueLearning() {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _continueFuture,
      builder: (context, snapshot) {
        final data = snapshot.data;

        return Container(
          padding: const EdgeInsets.all(9),
          decoration: _cardDecoration(radius: 16),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.play_circle_fill_rounded,
                    color: AppColors.orange,
                    size: 27,
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'Continue Learning',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  _viewAll(),
                ],
              ),

              const SizedBox(height: 9),

              Row(
                children: [
                  Container(
                    width: 96,
                    height: 76,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF14294D),
                          Color(0xFF172E68),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.orange.withValues(alpha: 0.55),
                      ),
                    ),
                    child: const Icon(
                      Icons.terminal_rounded,
                      color: Color(0xFF79D9FF),
                      size: 40,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          snapshot.hasError
                              ? 'Web Technologies'
                              : _continueTitle(data),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          _continueSubtitle(data),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10,
                          ),
                        ),

                        const SizedBox(height: 7),

                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: const LinearProgressIndicator(
                                  value: 0.70,
                                  minHeight: 6,
                                  backgroundColor: Color(0xFF49301B),
                                  valueColor: AlwaysStoppedAnimation(
                                    AppColors.amber,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '70%',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 6),

                        _gradientPill('▶  Continue'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // EXAMS AND QUIZZES

  Widget _buildExamAndQuiz() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _compactPanel(
            title: 'Upcoming Examinations',
            icon: Icons.calendar_month_rounded,
            trailing: 'View All',
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2C1B10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.orange.withValues(alpha: 0.55),
                    ),
                  ),
                  child: const Column(
                    children: [
                      Text(
                        'NOV',
                        style: TextStyle(
                          color: AppColors.amber,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '20',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 7),

                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ICT Paper 1',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        '9:00 AM - 12:00 PM',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 8,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Registered',
                        style: TextStyle(
                          color: AppColors.amber,
                          fontSize: 8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 7),

        Expanded(
          child: _compactPanel(
            title: 'Pending Quizzes & Assignments',
            icon: Icons.assignment_rounded,
            trailing: 'View All',
            child: Row(
              children: [
                Container(
                  width: 37,
                  height: 37,
                  decoration: const BoxDecoration(
                    color: Color(0xFF8654D9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.assignment_turned_in_rounded,
                    color: Colors.white,
                    size: 21,
                  ),
                ),

                const SizedBox(width: 7),

                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quiz - OOP Concepts',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Due: Tomorrow',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 8,
                        ),
                      ),
                    ],
                  ),
                ),

                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.amber,
                  size: 23,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // RECOMMENDED COURSES AND PROGRESS

  Widget _buildRecommendedAndProgress() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 6,
          child: _compactPanel(
            title: 'Recommended For You',
            icon: Icons.lightbulb_rounded,
            trailing: 'View All',
            child: Row(
              children: [
                Expanded(
                  child: _recommendedItem(
                    Icons.terminal_rounded,
                    'Java\nProgramming',
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: _recommendedItem(
                    Icons.language_rounded,
                    'Computer\nNetworks',
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: _recommendedItem(
                    Icons.storage_rounded,
                    'Databases',
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 7),

        Expanded(
          flex: 5,
          child: _compactPanel(
            title: 'Your Progress',
            icon: Icons.bar_chart_rounded,
            trailing: 'View Details',
            child: Column(
              children: [
                _progressRow('Quizzes', 0.82, '82%'),
                const SizedBox(height: 9),
                _progressRow('Exams', 0.68, '68%'),
                const SizedBox(height: 9),
                _progressRow('Lessons', 0.90, '90%'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _recommendedItem(
    IconData icon,
    String title,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 3,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF14294D),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.orange.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 49,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF1B3972),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF80D9FF),
              size: 27,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            title,
            textAlign: TextAlign.left,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8,
              height: 1.25,
            ),
          ),

          const SizedBox(height: 5),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              gradient: AppColors.accentGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Start  →',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF241309),
                fontWeight: FontWeight.bold,
                fontSize: 8,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressRow(
    String label,
    double value,
    String percentage,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 9,
                ),
              ),
            ),
            Text(
              percentage,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 9,
              ),
            ),
          ],
        ),

        const SizedBox(height: 4),

        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 6,
            backgroundColor: const Color(0xFF49301B),
            valueColor: const AlwaysStoppedAnimation(
              AppColors.amber,
            ),
          ),
        ),
      ],
    );
  }

  // RECENT ACTIVITY

  Widget _buildRecentActivity() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _activityFuture,
      builder: (context, snapshot) {
        final activities = snapshot.data ?? [];

        final items = activities.isNotEmpty
            ? activities
            : [
                {
                  'title': 'Completed Quiz - Web Technologies',
                },
              ];

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 10,
          ),
          decoration: _cardDecoration(radius: 17),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    color: AppColors.amber,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Recent Activity',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _viewAll(),
                ],
              ),

              const SizedBox(height: 10),

              for (int i = 0; i < items.length; i++) ...[
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: 19,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        _activityTitle(items[i]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    if (i == 0)
                      const Text(
                        '2 hours ago',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 8,
                        ),
                      ),
                  ],
                ),
                if (i != items.length - 1)
                  const SizedBox(height: 9),
              ],
            ],
          ),
        );
      },
    );
  }

  // COMMON UI HELPERS

  Widget _compactPanel({
    required String title,
    required IconData icon,
    required String trailing,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: _cardDecoration(radius: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: AppColors.amber,
                size: 15,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 9,
                  ),
                ),
              ),
              Text(
                trailing,
                style: const TextStyle(
                  color: AppColors.amber,
                  fontSize: 7,
                ),
              ),
            ],
          ),

          const SizedBox(height: 7),

          child,
        ],
      ),
    );
  }

  Widget _gradientPill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        gradient: AppColors.accentGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF241309),
          fontWeight: FontWeight.w800,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _viewAll() {
    return const Text(
      'View All →',
      style: TextStyle(
        color: AppColors.amber,
        fontSize: 9,
      ),
    );
  }

  BoxDecoration _cardDecoration({
    double radius = 15,
  }) {
    return BoxDecoration(
      color: const Color(0xFF211309),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: AppColors.orange.withValues(alpha: 0.75),
        width: 1.1,
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.orange.withValues(alpha: 0.08),
          blurRadius: 10,
        ),
      ],
    );
  }
}