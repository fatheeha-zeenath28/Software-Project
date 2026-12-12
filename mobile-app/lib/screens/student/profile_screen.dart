import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import 'my_library_screen.dart';
import '../role_select_screen.dart';
import 'learning_history_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.api,
  });

  final ApiService api;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<String, dynamic>> _summaryFuture;
  late Future<List<Map<String, dynamic>>> _activityFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    _summaryFuture = widget.api.getLearningSummary();
    _activityFuture = widget.api.getRecentActivity(
      type: 'LESSON_VIEW',
      limit: 5,
    );
  }

  Future<void> _refresh() async {
    setState(_loadData);
    await Future.wait([_summaryFuture, _activityFuture]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: AppColors.orange,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              const Text(
                'My Profile',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              _buildProfileHeader(),
              const SizedBox(height: 16),

              _buildComingSoonSummary(),
              const SizedBox(height: 20),

              _sectionTitle('My Progress', Icons.auto_graph_rounded),
              const SizedBox(height: 12),
              _buildProgressSection(),

              const SizedBox(height: 20),

              _sectionTitle('Learning Activity', Icons.show_chart_rounded),
              const SizedBox(height: 12),
              _buildActivitySection(),

              const SizedBox(height: 20),

              _sectionTitle('Learning History', Icons.history_rounded),
              const SizedBox(height: 12),

              Container(
                decoration: _cardDecoration(),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  child: ListTile(
                  leading: const Icon(
                    Icons.history_rounded,
                    color: AppColors.orange,
                  ),
                  title: const Text(
                    'View Learning History',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Text(
                    'View all your learning activities',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.orange,
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LearningHistoryScreen(api: widget.api),
                      ),
                    );
                  },
                ),
                ),
              ),

              const SizedBox(height: 20),

              _sectionTitle('Topic Performance', Icons.layers_rounded),
              const SizedBox(height: 12),
              _comingSoonCard('Topic-wise performance will be available soon.'),

              const SizedBox(height: 20),

              _sectionTitle('Achievements', Icons.emoji_events_rounded),
              const SizedBox(height: 12),
              _comingSoonCard('Your achievements will appear here in a future sprint.'),

              const SizedBox(height: 20),

              _sectionTitle('My Library', Icons.menu_book_rounded),
              const SizedBox(height: 12),
              _libraryCard(),

              const SizedBox(height: 16),

              Container(
                width: double.infinity,
                decoration: _cardDecoration(),
                child: ListTile(
                  leading: const Icon(
                    Icons.swap_horiz_rounded,
                    color: AppColors.orange,
                  ),
                  title: const Text(
                    'Switch Role',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: const Text(
                    'Switch between Student and Teacher',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.orange,
                  ),
                  onTap: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (_) => RoleSelectScreen(api: widget.api),
                      ),
                      (_) => false,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF351B0A),
            Color(0xFF170D07),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.65)),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.12),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.menu_book_rounded,
                  color: AppColors.orange, size: 32),
              SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ICTify',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Digital Learning Platform',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              Spacer(),
              Icon(Icons.settings_outlined, color: AppColors.orange),
            ],
          ),
          const SizedBox(height: 24),
          const Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.orange,
                child: Icon(
                  Icons.person_rounded,
                  size: 38,
                  color: Colors.black,
                ),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ICT Student',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'A/L ICT Student',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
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
  }

  Widget _buildComingSoonSummary() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
      decoration: _cardDecoration(),
      child: const Row(
        children: [
          Expanded(child: _MiniStat(icon: Icons.emoji_events, title: 'Rank', value: 'Coming Soon')),
          _VerticalDivider(),
          Expanded(child: _MiniStat(icon: Icons.layers, title: 'Learning Score', value: 'Coming Soon')),
          _VerticalDivider(),
          Expanded(child: _MiniStat(icon: Icons.local_fire_department, title: 'Streak', value: 'Coming Soon')),
        ],
      ),
    );
  }

  Widget _buildProgressSection() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _summaryFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loadingCard();
        }

        if (snapshot.hasError) {
          return _errorCard('Could not load learning progress.');
        }

        final data = snapshot.data ?? {};

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              _progressRow(
                Icons.menu_book_rounded,
                'Lessons Viewed',
                data['lessonsViewed'],
              ),
              const SizedBox(height: 16),
              _progressRow(
                Icons.play_circle_outline,
                'Videos Completed',
                data['videosCompleted'],
              ),
              const SizedBox(height: 16),
              _progressRow(
                Icons.download_outlined,
                'Resources Downloaded',
                data['resourcesDownloaded'],
              ),
              const SizedBox(height: 16),
              _progressRow(
                Icons.picture_as_pdf_outlined,
                'Past Papers Viewed',
                data['pastPapersViewed'],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _progressRow(IconData icon, String title, dynamic value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.orange, size: 21),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 12,
            ),
          ),
        ),
        Text(
          value?.toString() ?? '—',
          style: const TextStyle(
            color: AppColors.orange,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildActivitySection() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _activityFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loadingCard();
        }

        if (snapshot.hasError) {
          return _errorCard('Could not load learning activity.');
        }

        final activities = snapshot.data ?? [];

        if (activities.isEmpty) {
          return _comingSoonCard('No learning activity recorded yet.');
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            children: activities.map((activity) {
              final title = activity['title']?.toString() ?? 'Lesson viewed';
              final date = activity['createdAt']?.toString() ?? '';

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: AppColors.orange,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            date.isEmpty ? 'Lesson viewed' : _formatDate(date),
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
              );
            }).toList(),
          ),
        );
      },
    );
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return value;
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _libraryCard() {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MyLibraryScreen(
              api: widget.api,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: _cardDecoration(),
        child: const Row(
          children: [
            Icon(
              Icons.menu_book_rounded,
              color: AppColors.orange,
              size: 30,
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Library',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Saved notes, videos and downloads',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.orange),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppColors.orange, size: 19),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _comingSoonCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Text(
        message,
        style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _loadingCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: const Center(
        child: CircularProgressIndicator(color: AppColors.orange),
      ),
    );
  }

  Widget _errorCard(String message) {
    return _comingSoonCard(message);
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: const Color(0xFF1A110B),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: AppColors.orange.withValues(alpha: 0.45),
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.orange.withValues(alpha: 0.07),
          blurRadius: 12,
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Icon(icon, color: AppColors.orange, size: 20),
          const SizedBox(height: 7),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.orange,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      width: 1,
      color: AppColors.orange.withValues(alpha: 0.35),
    );
  }
}
