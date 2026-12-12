import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import 'lesson_screen.dart';

class SyllabusScreen extends StatefulWidget {
  const SyllabusScreen({
    super.key,
    required this.api,
    required this.subject,
  });

  final ApiService api;
  final Subject subject;

  @override
  State<SyllabusScreen> createState() => _SyllabusScreenState();
}

class _SyllabusScreenState extends State<SyllabusScreen> {
  late Future<List<TopicNode>> _future;
  final TextEditingController _searchController =
      TextEditingController();

  String _search = '';

  @override
  void initState() {
    super.initState();
    _future = widget.api.getSyllabus(widget.subject.id);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _countTopics(List<TopicNode> topics) {
    return topics.fold(
      0,
      (sum, topic) => sum + 1 + _countTopics(topic.children),
    );
  }

  int _countLessons(List<TopicNode> topics) {
    return topics.fold(
      0,
      (sum, topic) =>
          sum + topic.lessons.length + _countLessons(topic.children),
    );
  }

  List<TopicNode> _filterTopics(List<TopicNode> topics) {
    if (_search.isEmpty) return topics;

    final result = <TopicNode>[];

    for (final topic in topics) {
      final filteredChildren = _filterTopics(topic.children);
      final filteredLessons = topic.lessons
          .where((lesson) =>
              lesson.title.toLowerCase().contains(_search.toLowerCase()))
          .toList();

      final matchesTopic =
          topic.title.toLowerCase().contains(_search.toLowerCase());

      if (matchesTopic ||
          filteredChildren.isNotEmpty ||
          filteredLessons.isNotEmpty) {
        result.add(
          TopicNode(
            id: topic.id,
            title: topic.title,
            children: matchesTopic ? topic.children : filteredChildren,
            lessons: matchesTopic ? topic.lessons : filteredLessons,
          ),
        );
      }
    }

    return result;
  }

  Future<void> _refresh() async {
    final future = widget.api.getSyllabus(widget.subject.id);
    setState(() => _future = future);
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          'Course Syllabus',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: FutureBuilder<List<TopicNode>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.orange,
              ),
            );
          }

          if (snapshot.hasError) {
            return _SyllabusError(
              message: '${snapshot.error}',
              onRetry: _refresh,
            );
          }

          final topics = snapshot.data ?? [];
          final visibleTopics = _filterTopics(topics);

          if (topics.isEmpty) {
            return const Center(
              child: Text(
                'Syllabus not published yet.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.orange,
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                _SyllabusHeader(
                  subject: widget.subject,
                  topicCount: _countTopics(topics),
                  lessonCount: _countLessons(topics),
                ),
                const SizedBox(height: 22),

                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() => _search = value.trim());
                  },
                  decoration: const InputDecoration(
                    prefixIcon: Icon(
                      Icons.search,
                      color: AppColors.orange,
                    ),
                    hintText: 'Search lessons in this course...',
                  ),
                ),

                const SizedBox(height: 22),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Course Topics',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${_countLessons(visibleTopics)} lessons',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                if (visibleTopics.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No matching topics or lessons found.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                else
                  ...List.generate(
                    visibleTopics.length,
                    (index) => TopicTile(
                      key: ValueKey(visibleTopics[index].id),
                      api: widget.api,
                      topic: visibleTopics[index],
                      number: '${index + 1}',
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SyllabusHeader extends StatelessWidget {
  const _SyllabusHeader({
    required this.subject,
    required this.topicCount,
    required this.lessonCount,
  });

  final Subject subject;
  final int topicCount;
  final int lessonCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.accentGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.18),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_tree_rounded,
                color: Colors.black,
                size: 34,
              ),
              const Spacer(),
              const Icon(
                Icons.auto_stories_rounded,
                color: Colors.black,
                size: 42,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            subject.name,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Explore topics, lessons and learning materials.',
            style: TextStyle(
              color: Colors.black.withValues(alpha: 0.75),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _HeaderStat(
                icon: Icons.account_tree_outlined,
                value: '$topicCount',
                label: 'Topics',
              ),
              const SizedBox(width: 26),
              _HeaderStat(
                icon: Icons.play_lesson_outlined,
                value: '$lessonCount',
                label: 'Lessons',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.black, size: 20),
        const SizedBox(width: 7),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class TopicTile extends StatelessWidget {
  const TopicTile({
    super.key,
    required this.api,
    required this.topic,
    required this.number,
    this.depth = 0,
  });

  final ApiService api;
  final TopicNode topic;
  final String number;
  final int depth;

  @override
  Widget build(BuildContext context) {
    final isNested = depth > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isNested ? AppColors.surfaceHigh : AppColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: AppColors.orange.withValues(
            alpha: isNested ? 0.20 : 0.40,
          ),
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(17),
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
          tilePadding: EdgeInsets.only(
            left: 14 + depth * 12.0,
            right: 14,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
          iconColor: AppColors.orange,
          collapsedIconColor: AppColors.textMuted,
          leading: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.orange.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: AppColors.amber,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          title: Text(
            topic.title,
            style: TextStyle(
              color: AppColors.text,
              fontWeight: isNested ? FontWeight.w500 : FontWeight.bold,
              fontSize: 13,
            ),
          ),
          subtitle: Text(
            '${topic.totalLessons} lesson(s)',
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 10,
            ),
          ),
          children: [
            for (var i = 0; i < topic.children.length; i++)
              TopicTile(
                api: api,
                topic: topic.children[i],
                number: '$number.${i + 1}',
                depth: depth + 1,
              ),

            ...topic.lessons.map(
              (lesson) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(17),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: EdgeInsets.only(
                      left: 20 + depth * 12.0,
                      right: 12,
                    ),
                    leading: const Icon(
                      Icons.play_circle_fill_rounded,
                      color: AppColors.amber,
                      size: 22,
                    ),
                    title: Text(
                      lesson.title,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.orange,
                      size: 20,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LessonScreen(
                            api: api,
                            lessonId: lesson.id,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      )
    );
  }
}

class _SyllabusError extends StatelessWidget {
  const _SyllabusError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: AppColors.orange,
              size: 44,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => onRetry(),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}