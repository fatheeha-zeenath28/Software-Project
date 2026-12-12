import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/models.dart';
import '../../models/content_models.dart';
import '../../services/api_service.dart';
import '../../services/video_api.dart';
import '../../services/download_service.dart';
import '../../theme/app_colors.dart';
import 'video_player_screen.dart';

class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.api, required this.lessonId});

  final ApiService api;
  final int lessonId;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late final VideoApi videoApi;
  late Future<LessonDetail> lessonFuture;
  late Future<List<Map<String, dynamic>>> videosFuture;

  final DownloadService _downloadService = DownloadService();
  final TextEditingController _resourceSearchController =
      TextEditingController();

  String _resourceSearchQuery = '';
  String _selectedType = 'All';

  @override
  void initState() {
    super.initState();

    videoApi = VideoApi(widget.api);
    lessonFuture = widget.api.getLesson(widget.lessonId);
    videosFuture = videoApi.list(lessonId: widget.lessonId);
  }

  @override
  void dispose() {
    _resourceSearchController.dispose();
    super.dispose();
  }

  Future<void> _toggleResourceBookmark(ResourceItem resource) async {
    try {
      if (resource.isBookmarked) {
        await widget.api.removeResourceBookmark(resource.id);
      } else {
        await widget.api.bookmarkResource(resource.id);
      }

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            resource.isBookmarked ? 'Bookmark removed' : 'Resource bookmarked',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Bookmark failed: $e')));
    }
  }

  Future<void> _refresh() async {
    setState(() {
      lessonFuture = widget.api.getLesson(widget.lessonId);
      videosFuture = videoApi.list(lessonId: widget.lessonId);
    });

    await lessonFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          'Lesson',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: FutureBuilder<LessonDetail>(
        future: lessonFuture,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.orange),
            );
          }

          if (snap.hasError) {
            return _ErrorState(
              message: 'Unable to load lesson details.',
              onRetry: _refresh,
            );
          }

          if (!snap.hasData) {
            return const Center(
              child: Text(
                'Lesson not found.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            );
          }

          final lesson = snap.data!;

          return RefreshIndicator(
            color: AppColors.orange,
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                _buildLessonHeader(lesson),
                const SizedBox(height: 26),

                _buildSectionHeading(
                  'Lesson Resources',
                  'Study materials for this lesson',
                  Icons.folder_open_rounded,
                ),
                const SizedBox(height: 14),

                _buildResourceSearch(),
                const SizedBox(height: 12),

                _buildResourceFilters(),
                const SizedBox(height: 14),

                _buildResources(lesson),

                const SizedBox(height: 28),

                _buildSectionHeading(
                  'Lesson Videos',
                  'Watch and continue learning',
                  Icons.play_circle_outline_rounded,
                ),
                const SizedBox(height: 14),

                _buildVideos(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLessonHeader(LessonDetail lesson) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.accentGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.menu_book_rounded,
                color: Colors.black,
                size: 30,
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'LESSON',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          Text(
            lesson.title,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              height: 1.3,
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              const Icon(
                Icons.school_outlined,
                color: Colors.black87,
                size: 16,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  lesson.subjectName,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 7),

          Row(
            children: [
              const Icon(
                Icons.account_tree_outlined,
                color: Colors.black87,
                size: 16,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  lesson.topicTitle,
                  style: const TextStyle(color: Colors.black87, fontSize: 12),
                ),
              ),
            ],
          ),

          const SizedBox(height: 7),

          Row(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                color: Colors.black87,
                size: 16,
              ),
              const SizedBox(width: 7),
              Text(
                'By ${lesson.teacherName}',
                style: const TextStyle(color: Colors.black87, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading(String title, String subtitle, IconData icon) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.orange.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.amber, size: 21),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResourceSearch() {
    return TextField(
      controller: _resourceSearchController,
      onChanged: (value) {
        setState(() {
          _resourceSearchQuery = value.trim().toLowerCase();
        });
      },
      style: const TextStyle(color: AppColors.text, fontSize: 13),
      decoration: InputDecoration(
        hintText: 'Search resources...',
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.orange),
        suffixIcon: _resourceSearchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.textMuted,
                ),
                onPressed: () {
                  _resourceSearchController.clear();
                  setState(() {
                    _resourceSearchQuery = '';
                  });
                },
              )
            : null,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: AppColors.orange.withValues(alpha: 0.45),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.orange, width: 1.4),
        ),
      ),
    );
  }

  Widget _buildResourceFilters() {
    final filters = ['All', 'Notes', 'Supplementary'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final selected = _selectedType == filter;

          return Padding(
            padding: const EdgeInsets.only(right: 9),
            child: ChoiceChip(
              label: Text(filter),
              selected: selected,
              onSelected: (_) {
                setState(() {
                  _selectedType = filter;
                });
              },
              selectedColor: AppColors.orange,
              backgroundColor: AppColors.surface,
              side: BorderSide(
                color: selected
                    ? AppColors.orange
                    : AppColors.orange.withValues(alpha: 0.25),
              ),
              labelStyle: TextStyle(
                color: selected ? Colors.black : AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildResources(LessonDetail lesson) {
    return FutureBuilder<List<ResourceItem>>(
      future: widget.api.getResources(topicId: lesson.topicId),
      builder: (context, resourceSnap) {
        if (resourceSnap.connectionState != ConnectionState.done) {
          return const _LoadingCard();
        }

        if (resourceSnap.hasError) {
          return _ErrorCard(
            message: 'Unable to load resources.',
            onRetry: () {
              setState(() {});
            },
          );
        }

        final allResources = resourceSnap.data ?? [];

        final resources = allResources.where((resource) {
          final matchesSearch =
              resource.title.toLowerCase().contains(_resourceSearchQuery) ||
              resource.fileName.toLowerCase().contains(_resourceSearchQuery);

          final matchesType =
              _selectedType == 'All' ||
              resource.type.label.toLowerCase() == _selectedType.toLowerCase();

          return matchesSearch && matchesType;
        }).toList();

        if (resources.isEmpty) {
          return _EmptyCard(
            icon: Icons.folder_open_rounded,
            title: allResources.isEmpty
                ? 'No resources available yet'
                : 'No matching resources found',
            subtitle: allResources.isEmpty
                ? 'Learning materials will appear here.'
                : 'Try another search or filter.',
          );
        }

        return Column(
          children: resources.map((resource) {
            return _ResourceCard(
              resource: resource,
              onTap: () => _showResourceDetails(context, resource),
              onBookmarkTap: () => _toggleResourceBookmark(resource),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildVideos() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: videosFuture,
      builder: (context, videoSnap) {
        if (videoSnap.connectionState != ConnectionState.done) {
          return const _LoadingCard();
        }

        if (videoSnap.hasError) {
          return _ErrorCard(
            message: 'Unable to load videos.',
            onRetry: () {
              setState(() {
                videosFuture = videoApi.list(lessonId: widget.lessonId);
              });
            },
          );
        }

        final videos = videoSnap.data ?? [];

        if (videos.isEmpty) {
          return const _EmptyCard(
            icon: Icons.ondemand_video_rounded,
            title: 'No videos available yet',
            subtitle: 'Lesson videos will appear here.',
          );
        }

        return Column(
          children: videos.map((video) {
            final id = video['id'] as int;
            final title = video['title']?.toString() ?? 'Untitled video';
            final duration = video['durationSeconds'] as int? ?? 0;

            final progress = video['myProgress'] as Map<String, dynamic>?;

            final completion = progress?['completionPercent'] as num? ?? 0;

            final completed = progress?['completedAt'] != null;

            return _VideoCard(
              title: title,
              duration: duration,
              completion: completion.toDouble(),
              completed: completed,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => VideoPlayerScreen(
                      videoApi: videoApi,
                      videoId: id,
                      title: title,
                    ),
                  ),
                );
              },
            );
          }).toList(),
        );
      },
    );
  }

  void _showResourceDetails(BuildContext context, ResourceItem resource) {
    bool isBookmarked = resource.isBookmarked;
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            Future<void> openResource({required bool download}) async {
              setSheetState(() => isLoading = true);

              try {
                final url = await widget.api.getResourceFileUrl(
                  resource.id,
                  download: download,
                );

                if (download) {
                  await _downloadService.downloadFile(
                    resourceId: resource.id,
                    title: resource.title,
                    url: url,
                  );

                  if (!mounted) return;

                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(
                      content: Text('Resource downloaded successfully!'),
                    ),
                  );
                } else {
                  final launched = await launchUrl(
                    Uri.parse(url),
                    mode: LaunchMode.externalApplication,
                  );

                  if (!launched) {
                    throw Exception('Could not open the resource.');
                  }
                }
              } catch (e) {
                if (!mounted) return;

                ScaffoldMessenger.of(this.context)
                    .showSnackBar(SnackBar(content: Text('Error: $e')));
              } finally {
                if (sheetContext.mounted) {
                  setSheetState(() => isLoading = false);
                }
              }
            }

            Future<void> toggleBookmark() async {
              setSheetState(() => isLoading = true);

              try {
                if (isBookmarked) {
                  await widget.api.removeResourceBookmark(resource.id);
                } else {
                  await widget.api.bookmarkResource(resource.id);
                }

                if (!sheetContext.mounted) return;

                setSheetState(() {
                  isBookmarked = !isBookmarked;
                });

                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isBookmarked
                            ? 'Resource bookmarked'
                            : 'Bookmark removed',
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(this.context)
                      .showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              } finally {
                if (sheetContext.mounted) {
                  setSheetState(() => isLoading = false);
                }
              }
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.textMuted.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    Row(
                      children: [
                        const Icon(
                          Icons.insert_drive_file_rounded,
                          color: AppColors.orange,
                          size: 26,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            resource.title,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    Text(
                      '${resource.type.label}  •  ${formatBytes(resource.sizeBytes)}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 22),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: isLoading
                            ? null
                            : () => openResource(download: false),
                        icon: const Icon(Icons.visibility_outlined),
                        label: const Text('Preview'),
                      ),
                    ),

                    const SizedBox(height: 9),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isLoading || !resource.isDownloadable
                            ? null
                            : () => openResource(download: true),
                        icon: const Icon(Icons.download_rounded),
                        label: const Text('Download'),
                      ),
                    ),

                    const SizedBox(height: 9),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: isLoading ? null : toggleBookmark,
                        icon: Icon(
                          isBookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                        ),
                        label: Text(
                          isBookmarked ? 'Remove Bookmark' : 'Add Bookmark',
                        ),
                      ),
                    ),

                    if (isLoading) ...[
                      const SizedBox(height: 16),
                      const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.orange,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ResourceCard extends StatelessWidget {
  const _ResourceCard({
    required this.resource,
    required this.onTap,
    required this.onBookmarkTap,
  });

  final ResourceItem resource;
  final VoidCallback onTap;
  final VoidCallback onBookmarkTap;

  @override
  Widget build(BuildContext context) {
    final isPdf = resource.isPdf;

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.24)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(17),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.orange.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    isPdf
                        ? Icons.picture_as_pdf_rounded
                        : Icons.insert_drive_file_rounded,
                    color: AppColors.amber,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        resource.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${resource.type.label} • ${formatBytes(resource.sizeBytes)}',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        resource.createdAt != null
                            ? 'Uploaded: ${DateFormat('dd MMM yyyy').format(resource.createdAt!)}'
                            : 'Upload date unavailable',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),

                IconButton(
                  tooltip: resource.isBookmarked
                      ? 'Remove bookmark'
                      : 'Add bookmark',
                  onPressed: onBookmarkTap,
                  icon: Icon(
                    resource.isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: AppColors.orange,
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.orange,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VideoCard extends StatelessWidget {
  const _VideoCard({
    required this.title,
    required this.duration,
    required this.completion,
    required this.completed,
    required this.onTap,
  });

  final String title;
  final int duration;
  final double completion;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final safeProgress = (completion / 100).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.24)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(17),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: AppColors.accentGradient,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.black,
                    size: 29,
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
                          color: AppColors.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),

                      Text(
                        '${(duration / 60).ceil()} min',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),

                      const SizedBox(height: 9),

                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: safeProgress,
                          minHeight: 5,
                          backgroundColor: AppColors.surfaceHigh,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.orange,
                          ),
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        completed
                            ? 'Completed'
                            : '${completion.toStringAsFixed(0)}% completed',
                        style: TextStyle(
                          color: completed
                              ? AppColors.amber
                              : AppColors.textMuted,
                          fontSize: 10,
                          fontWeight: completed
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 7),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.orange,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.20)),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.orange, size: 30),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: AppColors.orange),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            color: AppColors.orange,
            size: 30,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: AppColors.orange,
              size: 46,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
