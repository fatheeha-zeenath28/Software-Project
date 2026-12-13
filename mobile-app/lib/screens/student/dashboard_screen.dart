import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import 'learning_history_screen.dart';
import '../../services/video_api.dart';
import 'video_player_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.api});

  final ApiService api;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<Map<String, dynamic>?> _continueFuture;
  late Future<List<Map<String, dynamic>>> _activityFuture;
  late Future<Map<String, dynamic>> _summaryFuture;
  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  void _loadDashboard() {
    _continueFuture = widget.api.getContinueLearning();
    _activityFuture = widget.api.getRecentActivity(limit: 3);
    _summaryFuture = widget.api.getLearningSummary();
  }

  Future<void> _refresh() async {
    setState(_loadDashboard);

    await Future.wait([_continueFuture, _activityFuture, _summaryFuture]);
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

  IconData _activityIcon(String? type) {
    switch (type?.toUpperCase()) {
      case 'LESSON_VIEW':
        return Icons.menu_book_rounded;
      case 'VIDEO_START':
        return Icons.play_circle_outline_rounded;
      case 'VIDEO_COMPLETE':
        return Icons.check_circle_outline_rounded;
      case 'RESOURCE_VIEW':
        return Icons.description_outlined;
      case 'RESOURCE_DOWNLOAD':
        return Icons.download_rounded;
      case 'PAST_PAPER_VIEW':
        return Icons.visibility_rounded;
      case 'PAST_PAPER_DOWNLOAD':
        return Icons.file_download_rounded;
      default:
        return Icons.history_rounded;
    }
  }

  String? _activityDate(Map<String, dynamic> item) {
    final value = item['createdAt'];

    if (value == null) return null;

    final date = DateTime.tryParse(value.toString());

    if (date == null) return null;

    return '${date.day}/${date.month}/${date.year}';
  }

  void _openLearningHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LearningHistoryScreen(api: widget.api)),
    );
  }

  void _openContinueVideo(Map<String, dynamic> data) {
    final rawVideoId = data['id'];
    final videoTitle = data['title']?.toString();

    if (rawVideoId is! num || videoTitle == null || videoTitle.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Video information is unavailable.')),
      );
      return;
    }

    final videoApi = VideoApi(widget.api);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoPlayerScreen(
          videoApi: videoApi,
          videoId: rawVideoId.toInt(),
          title: videoTitle,
        ),
      ),
    );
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
                Padding(
                  padding: const EdgeInsets.only(bottom: 31),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _buildHero(),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: -31,
                        child: _buildStats(),
                      ),
                    ],
                  ),
                ),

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
            padding: const EdgeInsets.fromLTRB(12, 38, 12, 40),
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
                                Shadow(color: Colors.black87, blurRadius: 8),
                              ],
                            ),
                          ),
                          Text(
                            'Digital Learning Platform',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              shadows: [
                                Shadow(color: Colors.black87, blurRadius: 7),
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
                    shadows: [Shadow(color: Colors.black, blurRadius: 7)],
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
                          shadows: [Shadow(color: Colors.black, blurRadius: 9)],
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
                    shadows: [Shadow(color: Colors.black, blurRadius: 8)],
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

  Widget _heroIcon(IconData icon, {bool hasNotification = false}) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: const Color(0xE51A100A),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.7)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 21),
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

  Widget _profileTag(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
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
          Icon(icon, color: AppColors.amber, size: 17),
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

  Widget _buildStats() {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            Icons.emoji_events_rounded,
            '--/1000',
            'Overall Score',
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _statCard(
            Icons.workspace_premium_rounded,
            '#--',
            'Your Rank',
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _statCard(
            Icons.local_fire_department_rounded,
            '-- Days',
            'Learning Streak',
          ),
        ),
      ],
    );
  }

  Widget _statCard(IconData icon, String value, String label) {
    return Container(
      constraints: const BoxConstraints(minHeight: 62),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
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
          Icon(icon, color: AppColors.amber, size: 19),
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
            style: const TextStyle(color: Colors.white70, fontSize: 9),
          ),
        ],
      ),
    );
  }

  // AI TUTOR

  Widget _buildAiTutor() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: _cardDecoration(radius: 17),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF3A260F),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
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
                  style: TextStyle(color: AppColors.textMuted, fontSize: 10),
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

        final progress = data?['progress'];
        final completion = progress is Map
            ? (progress['completionPercent'] as num?)?.toDouble() ?? 0.0
            : 0.0;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(radius: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.orange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.play_circle_fill_rounded,
                      color: AppColors.amber,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Continue Learning',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pick up where you left off',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),

              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: CircularProgressIndicator(color: AppColors.orange),
                  ),
                )
              else if (snapshot.hasError)
                const Center(
                  child: Text(
                    'Unable to load your learning progress.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                  ),
                )
              else if (!hasLesson)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.menu_book_rounded,
                        color: AppColors.amber,
                        size: 34,
                      ),
                      SizedBox(height: 9),
                      Text(
                        'No lesson in progress',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Start watching a lesson video to track your progress.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: AppColors.orange.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              gradient: AppColors.accentGradient,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.black,
                              size: 36,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  subtitle ?? 'Continue your lesson',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Your Progress',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                            ),
                          ),
                          Text(
                            '${completion.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              color: AppColors.amber,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: (completion / 100).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: Colors.white12,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.orange,
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _openContinueVideo(data),
                          icon: const Icon(Icons.play_arrow_rounded, size: 19),
                          label: const Text('Continue Watching'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.orange,
                            foregroundColor: Colors.black,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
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

  Widget _placeholderContent(IconData icon, String message) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.amber, size: 25),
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
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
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
                    style: TextStyle(color: AppColors.textMuted, fontSize: 10),
                  ),
                )
              else if (activities.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'No recent activity yet. Your learning activities will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 10),
                  ),
                )
              else
                for (int i = 0; i < activities.length; i++) ...[
                  Row(
                    children: [
                      Icon(
                        _activityIcon(activities[i]['type']?.toString()),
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
                  if (i != activities.length - 1) const SizedBox(height: 9),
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
              Icon(icon, color: AppColors.amber, size: 15),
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
                style: const TextStyle(color: AppColors.amber, fontSize: 7),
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
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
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
    return TextButton(
      onPressed: _openLearningHistory,
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: const Text(
        'View All →',
        style: TextStyle(color: AppColors.amber, fontSize: 9),
      ),
    );
  }

  BoxDecoration _cardDecoration({double radius = 15}) {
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
