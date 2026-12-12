import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../services/api_service.dart';
import '../../models/content_models.dart';
import '../../services/download_service.dart';

class MyLibraryScreen extends StatefulWidget {
  const MyLibraryScreen({super.key, required this.api});

  final ApiService api;

  @override
  State<MyLibraryScreen> createState() => _MyLibraryScreenState();
}

class _MyLibraryScreenState extends State<MyLibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<List<ResourceItem>> _bookmarksFuture;
  final DownloadService _downloadService = DownloadService();
  late Future<List<Map<String, dynamic>>> _downloadsFuture;

  final List<String> _filters = ['All', 'Notes', 'Supplementary'];

  int _selectedFilter = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _bookmarksFuture = widget.api.getBookmarkedResources();
    _downloadsFuture = _downloadService.getDownloads();
  }

  void _refreshDownloads() {
    setState(() {
      _downloadsFuture = _downloadService.getDownloads();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _refreshBookmarks() {
    setState(() {
      _bookmarksFuture = widget.api.getBookmarkedResources();
    });
  }

  Future<void> _removeBookmark(ResourceItem resource) async {
    try {
      await widget.api.removeResourceBookmark(resource.id);

      if (!mounted) return;

      _refreshBookmarks();

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Bookmark removed')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to remove bookmark: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildTabs(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [_buildBookmarksTab(), _buildDownloadsTab()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            color: AppColors.amber,
          ),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Library',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Bookmarks & offline downloads',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 10),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.notifications_none_rounded,
            color: AppColors.amber,
            size: 25,
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.7)),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          gradient: AppColors.accentGradient,
          borderRadius: BorderRadius.circular(30),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.black,
        unselectedLabelColor: AppColors.textMuted,
        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        tabs: const [
          Tab(text: 'Bookmarks'),
          Tab(text: 'Downloads'),
        ],
      ),
    );
  }

  // ---------- Bookmarks ----------

  Widget _buildBookmarksTab() {
    return FutureBuilder<List<ResourceItem>>(
      future: _bookmarksFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Unable to load bookmarks',
                  style: TextStyle(color: AppColors.text),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _refreshBookmarks,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final allResources = snapshot.data ?? [];

        final resources = allResources.where((resource) {
          if (_selectedFilter == 1) {
            return resource.type == ResourceKind.note;
          }

          if (_selectedFilter == 2) {
            return resource.type == ResourceKind.supplementary;
          }

          return true;
        }).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildStorageCard(),
            const SizedBox(height: 18),
            _buildFilters(),
            const SizedBox(height: 18),
            if (resources.isEmpty)
              _buildEmptyState(
                'No bookmarks yet',
                'Your bookmarked resources will appear here.',
              )
            else
              ...resources.map(_buildResourceCard),
          ],
        );
      },
    );
  }

  Widget _buildResourceCard(ResourceItem resource) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: _cardDecoration(),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Icon(
          resource.isPdf
              ? Icons.picture_as_pdf_rounded
              : Icons.insert_drive_file_rounded,
          color: AppColors.orange,
          size: 30,
        ),
        title: Text(
          resource.title,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${resource.type.label} • ${formatBytes(resource.sizeBytes)}'
            '${resource.subjectName == null ? '' : '\n${resource.subjectName}'}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
          ),
        ),
        trailing: IconButton(
          tooltip: 'Remove bookmark',
          onPressed: () => _removeBookmark(resource),
          icon: const Icon(Icons.bookmark_rounded, color: AppColors.amber),
        ),
      ),
    );
  }

  // ---------- Downloads ----------

  Widget _buildDownloadsTab() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _downloadsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'Unable to load downloads',
              style: TextStyle(color: AppColors.text),
            ),
          );
        }

        final downloads = snapshot.data ?? [];

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildStorageCard(),
            const SizedBox(height: 18),
            if (downloads.isEmpty)
              _buildEmptyState(
                'No downloads yet',
                'Your downloaded resources will appear here.',
              )
            else
              ...downloads.map((item) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: _cardDecoration(),
                  child: ListTile(
                    leading: const Icon(
                      Icons.insert_drive_file_rounded,
                      color: AppColors.orange,
                      size: 30,
                    ),
                    title: Text(
                      item['title']?.toString() ?? 'Resource',
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      formatBytes((item['sizeBytes'] as num?)?.toInt() ?? 0),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                    trailing: PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_vert,
                        color: AppColors.textMuted,
                      ),
                      onSelected: (value) async {
                        final id = (item['id'] as num).toInt();

                        try {
                          if (value == 'open') {
                            await _downloadService.openFile(
                              item['path'].toString(),
                            );
                          } else if (value == 'delete') {
                            await _downloadService.deleteDownload(id);
                            _refreshDownloads();
                          }
                        } catch (e) {
                          if (!context.mounted) return;

                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text('Error: $e')));
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'open', child: Text('Open file')),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete download'),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
  // ---------- Shared widgets ----------

  Widget _buildEmptyState(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 45),
      child: Column(
        children: [
          Icon(
            Icons.folder_open_rounded,
            size: 55,
            color: AppColors.orange.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageCard() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.cloud_download_rounded, color: AppColors.orange),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Offline storage',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '— GB',
                style: TextStyle(color: AppColors.textMuted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: const LinearProgressIndicator(
              value: 0,
              minHeight: 7,
              backgroundColor: AppColors.surfaceHigh,
              valueColor: AlwaysStoppedAnimation(AppColors.amber),
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Download resources to access them offline',
            style: TextStyle(color: AppColors.textMuted, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(_filters.length, (index) {
          final selected = _selectedFilter == index;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(_filters[index]),
              selected: selected,
              onSelected: (_) {
                setState(() => _selectedFilter = index);
              },
              selectedColor: AppColors.orange,
              backgroundColor: AppColors.surface,
              labelStyle: TextStyle(
                color: selected ? Colors.black : AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
              side: BorderSide(color: AppColors.orange.withValues(alpha: 0.6)),
            ),
          );
        }),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: AppColors.orange.withValues(alpha: 0.7)),
      boxShadow: [
        BoxShadow(
          color: AppColors.orange.withValues(alpha: 0.12),
          blurRadius: 12,
        ),
      ],
    );
  }
}
