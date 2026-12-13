
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../theme/app_colors.dart';

class LearningHistoryScreen extends StatefulWidget {
  const LearningHistoryScreen({
    super.key,
    required this.api,
  });

  final ApiService api;

  @override
  State<LearningHistoryScreen> createState() =>
      _LearningHistoryScreenState();
}

class _LearningHistoryScreenState
    extends State<LearningHistoryScreen> {
  late Future<List<Map<String, dynamic>>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    _historyFuture = widget.api.getLearningHistory();
  }

  Future<void> _refresh() async {
    setState(_loadHistory);
    await _historyFuture;
  }

  DateTime? _readDate(Map<String, dynamic> item) {
    final value = item['createdAt'] ??
        item['timestamp'] ??
        item['date'];

    if (value == null) return null;

    return DateTime.tryParse(value.toString())?.toLocal();
  }

  String _getGroup(DateTime? date) {
    if (date == null) return 'Earlier';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final itemDay = DateTime(date.year, date.month, date.day);

    if (itemDay == today) return 'Today';
    if (itemDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    }

    return 'Earlier';
  }

  String _getTitle(Map<String, dynamic> item) {
    return item['title']?.toString() ??
        item['description']?.toString() ??
        item['type']?.toString().replaceAll('_', ' ') ??
        'Learning activity';
  }

  IconData _getIcon(String? type) {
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
      case 'QUIZ_ATTEMPT':
        return Icons.quiz_outlined;
      case 'EXAM_ATTEMPT':
        return Icons.assignment_outlined;
      case 'PAST_PAPER_VIEW':
        return Icons.visibility_rounded;
      case 'PAST_PAPER_DOWNLOAD':
        return Icons.file_download_rounded;
      default:
        return Icons.history_rounded;
    }
  }

  Widget _buildActivity(
    Map<String, dynamic> item,
  ) {
    final date = _readDate(item);
    final type = item['type']?.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.orange.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.orange.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              _getIcon(type),
              color: AppColors.orange,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getTitle(item),
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  date == null
                      ? 'Date unavailable'
                      : '${date.day}/${date.month}/${date.year} '
                          '${date.hour.toString().padLeft(2, '0')}:'
                          '${date.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroup(
    String title,
    List<Map<String, dynamic>> items,
  ) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: 18,
            bottom: 12,
          ),
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ...items.map(_buildActivity),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Learning History'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.orange,
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: AppColors.orange,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        setState(_loadHistory);
                      },
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final items = snapshot.data ?? [];

          final sorted = [...items]
            ..sort((a, b) {
              final da = _readDate(a);
              final db = _readDate(b);

              if (da == null) return 1;
              if (db == null) return -1;
              return db.compareTo(da);
            });

          final today = sorted
              .where((e) => _getGroup(_readDate(e)) == 'Today')
              .toList();

          final yesterday = sorted
              .where((e) => _getGroup(_readDate(e)) == 'Yesterday')
              .toList();

          final earlier = sorted
              .where((e) => _getGroup(_readDate(e)) == 'Earlier')
              .toList();

          return RefreshIndicator(
            color: AppColors.orange,
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 100),
                    child: Column(
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 60,
                          color: AppColors.textMuted,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No learning activity yet.',
                          style: TextStyle(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  _buildGroup('Today', today),
                  _buildGroup('Yesterday', yesterday),
                  _buildGroup('Earlier', earlier),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
