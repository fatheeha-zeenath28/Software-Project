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

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  void _loadDashboard() {
    _continueFuture = widget.api.getContinueLearning();
    _activityFuture = widget.api.getRecentActivity(
      type: 'LESSON_VIEW',
      limit: 5,
    );
  }

  Future<void> _refresh() async {
    setState(_loadDashboard);

    await Future.wait([
      _continueFuture,
      _activityFuture,
    ]);
  }

  String? _continueTitle(Map<String, dynamic>? data) {
    if (data == null) return null;

    final lesson = data['lesson'];

    if (lesson is Map && lesson['title'] != null) {
      return lesson['title'].toString();
    }

    return data['title']?.toString();
  }

  String? _continueSubtitle(Map<String, dynamic>? data) {
    if (data == null) return null;

    final topic = data['topic'];

    if (topic is Map && topic['title'] != null) {
      return topic['title'].toString();
    }

    return null;
  }

  String _activityTitle(Map<String, dynamic> item) {
    return item['title']?.toString() ??
        item['description']?.toString() ??
        item['action']?.toString() ??
        'Learning activity';
  }

  String? _activityDate(Map<String, dynamic> item) {
    final value = item['createdAt'];

    if (value == null) return null;

    final date = DateTime.tryParse(value.toString());

    if (date == null) return null;

    return '${date.day}/${date.month}/${date.year}';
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
                // Hero remains full width.
                _buildHero(),

                const SizedBox(height: 7),

                _withSideMargin(_buildStats()),

                const SizedBox(height: 7),

                _withSideMargin(_buildAiTutor()),

                const SizedBox(height: 7),

                _withSideMargin(_buildContinueLearning()),

                const SizedBox(height: 7),

                _withSideMargin(_buildExamAndQuiz()),

                const SizedBox(height: 7),

                _withSideMargin(_buildRecommendedAndProgress()),

                const SizedBox(height: 7),

                _withSideMargin(_buildRecentActivity()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // COMMON SIDE MARGIN

  Widget _withSideMargin(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: child,
    );
  }

  // HERO SECTION

  Widget _buildHero() {
    return SizedBox(
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/dashboard_bg.jpeg',
              fit: BoxFit.cover,
              alignment: const Alignment(0.55, 0.45),
            ),
          ),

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

                const Row(
                  children: [
                    Flexible(
                      child: Text(
                        'ICT Student',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          shadows: [
                            Shadow(color: Colors.black, blurRadius: 9),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(
                      Icons.workspace_premium_rounded,
                      color: AppColors.amber,
                      size: 18,
                    ),
                  ],
                ),

                const SizedBox(height: 4),

                const Text(
                  'Keep learning and achieve your goals! ✨',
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

                // Original Class and School cards preserved.
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 112,
                      child: _profileTag(
                        Icons.school_rounded,
                        'Class',
                        'Coming Soon',
                      ),
                    ),
                    const SizedBox(width: 7),
                    SizedBox(
                      width: 112,
                      child: _profileTag(
                        Icons.account_balance_rounded,
                        'School',
                        'Coming Soon',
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
            'Coming Soon',
            'Overall Score',
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _statCard(
            Icons.workspace_premium_rounded,
            'Coming Soon',
            'Your Rank',
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _statCard(
            Icons.local_fire_department_rounded,
            'Coming Soon',
            'Learning Streak',
          ),
        ),
      ],
    );
  }

  Widget _statCard(
    IconData icon,
    String value,
    String label,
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
          Icon(
            icon,
            color: AppColors.amber,
            size: 19,
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.amber,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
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
          _gradientPill('Coming Soon'),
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
        final title = _continueTitle(data);
        final subtitle = _continueSubtitle(data);
        final hasLesson = data != null && title != null;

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
                    child: Icon(
                      hasLesson
                          ? Icons.play_circle_outline_rounded
                          : Icons.menu_book_rounded,
                      color: const Color(0xFF79D9FF),
                      size: 40,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          snapshot.connectionState == ConnectionState.waiting
                              ? 'Loading...'
                              : snapshot.hasError
                                  ? 'Unable to load lesson'
                                  : hasLesson
                                      ? title
                                      : 'No lesson in progress',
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
                          snapshot.hasError
                              ? 'Please try again later'
                              : hasLesson
                                  ? subtitle ?? 'Continue your lesson'
                                  : 'Start a lesson to see it here',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10,
                          ),
                        ),

                        const SizedBox(height: 7),

                        if (hasLesson)
                          _gradientPill('▶  Continue')
                        else
                          const Text(
                            'Progress will appear here',
                            style: TextStyle(
                              color: AppColors.amber,
                              fontSize: 9,
                            ),
                          ),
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
            trailing: 'Coming Soon',
            child: _placeholderContent(
              Icons.event_note_rounded,
              'Upcoming examinations will appear here.',
            ),
          ),
        ),

        const SizedBox(width: 7),

        Expanded(
          child: _compactPanel(
            title: 'Pending Quizzes & Assignments',
            icon: Icons.assignment_rounded,
            trailing: 'Coming Soon',
            child: _placeholderContent(
              Icons.assignment_outlined,
              'Your pending tasks will appear here.',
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
            trailing: 'Coming Soon',
            child: _placeholderContent(
              Icons.auto_awesome_rounded,
              'Personalized recommendations will appear here.',
            ),
          ),
        ),

        const SizedBox(width: 7),

        Expanded(
          flex: 5,
          child: _compactPanel(
            title: 'Your Progress',
            icon: Icons.bar_chart_rounded,
            trailing: 'Coming Soon',
            child: _placeholderContent(
              Icons.insights_rounded,
              'Your learning progress will appear here.',
            ),
          ),
        ),
      ],
    );
  }

  Widget _placeholderContent(
    IconData icon,
    String message,
  ) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: AppColors.amber,
            size: 25,
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 9,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // RECENT ACTIVITY

  Widget _buildRecentActivity() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _activityFuture,
      builder: (context, snapshot) {
        final activities = snapshot.data ?? [];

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

              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    color: AppColors.orange,
                    strokeWidth: 2,
                  ),
                )
              else if (snapshot.hasError)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Unable to load recent activity.',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                )
              else if (activities.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'No recent activity yet. Your learning activities will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                )
              else
                for (int i = 0; i < activities.length; i++) ...[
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
                          _activityTitle(activities[i]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      if (_activityDate(activities[i]) != null)
                        Text(
                          _activityDate(activities[i])!,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 8,
                          ),
                        ),
                    ],
                  ),
                  if (i != activities.length - 1)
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