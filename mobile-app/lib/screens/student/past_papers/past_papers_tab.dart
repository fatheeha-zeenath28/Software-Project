import 'package:flutter/material.dart';
import '../../../models/content_models.dart';
import '../../../models/models.dart';
import '../../../services/api_service.dart';
import '../../../services/link_opener.dart';
import '../../../services/past_paper_api.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/filter_chips.dart';
import '../../../widgets/glow_card.dart';
import '../../../widgets/section_header.dart';

/// Library → Past Papers. Member 2 owns this file; Member 1's StudentShell shows it with PastPapersTab(api: ...).
/// AILP-106 (browse + filters) and AILP-107 (preview, download, marking schemes, recently viewed).
class PastPapersTab extends StatefulWidget {
  const PastPapersTab({super.key, required this.api});
  final ApiService api;
  @override
  State<PastPapersTab> createState() => _PastPapersTabState();
}

class _PastPapersTabState extends State<PastPapersTab> {
  static const _typeChips = {'All': null, 'Past paper': 'PAST_PAPER', 'Model paper': 'MODEL_PAPER'};
  late final _papers = PastPaperApi(widget.api);

  List<int> _years = [];
  List<TopicOption> _topics = [];
  String _chip = 'All';
  int? _year, _topicId;
  String _search = '';
  bool _schemesOnly = false;

  late Future<List<PastPaperItem>> _future = _load();
  late Future<List<ActivityItem>> _recent = _papers.recentlyViewed();

  @override
  void initState() {
    super.initState();
    _loadFilters();
  }

  /// Year and topic dropdowns. A failure here leaves the dropdown empty but the list still works.
  Future<void> _loadFilters() async {
    try {
      final years = await _papers.years();
      final subjects = await widget.api.getSubjects();
      final topics = subjects.isEmpty ? <TopicOption>[] : flattenTopics(await widget.api.getTopicTree(subjects.first.id));
      if (mounted) setState(() { _years = years..sort((a, b) => b.compareTo(a)); _topics = topics; });
    } catch (_) {
      // The dropdowns are optional: the paper list still loads without them.
    }
  }

  Future<List<PastPaperItem>> _load() =>
      _papers.list(year: _year, paperType: _typeChips[_chip], topicId: _topicId, search: _search);

  void _reload() => setState(() {
        _future = _load();
        _recent = _papers.recentlyViewed();
      });

  Future<void> _open(PastPaperItem p, {String part = 'paper', bool download = false}) async {
    await openSignedLink(context, () => _papers.fileUrl(p.id, part: part, download: download));
    if (mounted) setState(() => _recent = _papers.recentlyViewed()); // the view was just logged
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: [
        TextField(
          key: const Key('paperSearch'),
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search past papers'),
          textInputAction: TextInputAction.search,
          onSubmitted: (v) { _search = v; _reload(); },
        ),
        const SizedBox(height: 12),
        FilterChips(
          options: _typeChips.keys.toList(),
          selected: _chip,
          onSelected: (c) { _chip = c; _reload(); },
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: DropdownButtonFormField<int?>(
              key: const Key('yearFilter'),
              initialValue: _year,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Year', isDense: true),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('All years')),
                for (final y in _years) DropdownMenuItem<int?>(value: y, child: Text('$y')),
              ],
              onChanged: (v) { _year = v; _reload(); },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<int?>(
              initialValue: _topicId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Topic', isDense: true),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('All topics')),
                for (final t in _topics) DropdownMenuItem<int?>(value: t.id, child: Text(t.label, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) { _topicId = v; _reload(); },
            ),
          ),
        ]),
        const SizedBox(height: 16),
        _schemesBanner(),
        const SizedBox(height: 16),
        _recentlyViewed(),
        FutureBuilder<List<PastPaperItem>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
            }
            if (snap.hasError) {
              return Column(children: [
                Text(friendlyError(snap.error!), style: const TextStyle(color: AppColors.danger)),
                TextButton(onPressed: _reload, child: const Text('Retry')),
              ]);
            }
            final papers = snap.data!.where((p) => !_schemesOnly || p.hasScheme).toList()
              ..sort((a, b) => b.year != a.year ? b.year.compareTo(a.year) : a.paperPart.compareTo(b.paperPart));
            if (papers.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No papers match these filters.', style: TextStyle(color: AppColors.textMuted))),
              );
            }
            return Column(children: [for (final p in papers) _paperCard(p)]);
          },
        ),
      ]),
    );
  }

  Widget _schemesBanner() => GlowCard(
        key: const Key('schemesBanner'),
        highlighted: _schemesOnly,
        onTap: () => setState(() => _schemesOnly = !_schemesOnly),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(gradient: AppColors.accentGradient, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.fact_check_outlined, color: Colors.black),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Marking Schemes', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              Text(_schemesOnly ? 'Showing papers with a marking scheme · tap to show all'
                      : 'Check your answers against the official scheme · tap to filter',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ]),
          ),
          Icon(_schemesOnly ? Icons.check_circle : Icons.chevron_right, color: AppColors.orange),
        ]),
      );

  Widget _recentlyViewed() => FutureBuilder<List<ActivityItem>>(
        future: _recent,
        builder: (context, snap) {
          final items = snap.data ?? const <ActivityItem>[];
          if (items.isEmpty) return const SizedBox.shrink(); // hide quietly while loading, empty or on error
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionHeader(title: 'Recently Viewed'),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ActionChip(
                  avatar: const Icon(Icons.history, size: 16, color: AppColors.amber),
                  label: Text(items[i].title, overflow: TextOverflow.ellipsis),
                  backgroundColor: AppColors.surface,
                  side: BorderSide(color: AppColors.orange.withValues(alpha: 0.45)),
                  onPressed: items[i].refId == null
                      ? null
                      : () => openSignedLink(context, () => _papers.fileUrl(items[i].refId!)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const SectionHeader(title: 'Papers'),
          ]);
        },
      );

  Widget _paperCard(PastPaperItem p) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GlowCard(
          key: Key('paper${p.id}'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 60, height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.orange.withValues(alpha: 0.6))),
                child: Text('${p.year}', style: const TextStyle(color: AppColors.amber, fontWeight: FontWeight.w700, fontSize: 16)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${p.year} · A/L ICT ${p.partLabel}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  Text('${p.typeLabel} · ${p.medium.isEmpty ? '' : '${p.medium[0]}${p.medium.substring(1).toLowerCase()}'}',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  if (p.topicTitles.isNotEmpty)
                    Text(p.topicTitles.join(', '), maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.amber, fontSize: 11)),
                ]),
              ),
            ]),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(
                key: Key('preview${p.id}'),
                onPressed: () => _open(p),
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('Preview'),
              ),
              if (p.isDownloadable) // AILP-107: hidden when the admin made it view-only
                OutlinedButton.icon(
                  key: Key('download${p.id}'),
                  onPressed: () => _open(p, download: true),
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: const Text('Download'),
                ),
              if (p.hasScheme)
                FilledButton.icon(
                  key: Key('scheme${p.id}'),
                  onPressed: () => _open(p, part: 'scheme'),
                  icon: const Icon(Icons.fact_check_outlined, size: 18),
                  label: const Text('Marking scheme'),
                ),
            ]),
          ]),
        ),
      );
}