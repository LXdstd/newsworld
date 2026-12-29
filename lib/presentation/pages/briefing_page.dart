import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/models.dart';
import '../app_state.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 早报页：按日期倒序列表（储能/光伏/风电筛选）、详情长文阅读。
/// 正文全部来自本地数据库，离线可读；原文链接只作补充，用外部浏览器打开。
/// 新闻内容本身是中文资讯原文，保持中文，不做翻译（见 README「双语说明」）。
class BriefingListPage extends StatefulWidget {
  const BriefingListPage({super.key});

  @override
  State<BriefingListPage> createState() => _BriefingListPageState();
}

class _BriefingListPageState extends State<BriefingListPage> {
  String filter = 'all'; // all | storage | solar | wind | fav

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = context.watch<AppSettings>();
    final lang = settings.effectiveLanguage;
    final briefings = state.briefings;

    return Scaffold(
      appBar: AppBar(
        title: Text(settings.tr('briefing.title'),
            style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_outlined),
            tooltip: settings.tr('briefing.syncTooltip'),
            onPressed: () async {
              if (!state.online) {
                showSnack(context, settings.tr('briefing.offlineSnack'));
                return;
              }
              final r = await state.runSyncFromUrl();
              if (context.mounted) {
                showSnack(context, r.messageFor(lang));
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                for (final f in [
                  ('all', settings.tr('briefing.filterAll')),
                  ('storage', settings.tr('briefing.catStorage')),
                  ('solar', settings.tr('briefing.catSolar')),
                  ('wind', settings.tr('briefing.catWind')),
                  ('fav', settings.tr('briefing.filterFav')),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: CategoryChip(
                      label: f.$2,
                      selected: filter == f.$1,
                      onTap: () => setState(() => filter = f.$1),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: briefings.isEmpty
                ? EmptyState(settings.tr('briefing.empty'))
                : ListView.builder(
                    itemCount: briefings.length,
                    itemBuilder: (context, i) {
                      final b = briefings[i];
                      final items = b.items.where((it) {
                        if (filter == 'fav') {
                          return state.favNews.contains(it.id);
                        }
                        if (filter == 'all') return true;
                        return it.category == filter;
                      }).toList();
                      if (filter != 'all' && items.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return _BriefingCard(briefing: b, items: items);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _BriefingCard extends StatelessWidget {
  final Briefing briefing;
  final List<NewsItem> items;
  const _BriefingCard({required this.briefing, required this.items});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final lang = settings.effectiveLanguage;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => BriefingDetailPage(briefing: briefing)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatDateWithWeekday(lang, DateTime.parse(briefing.date)),
                style: const TextStyle(
                    color: AppColors.accent, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(briefing.theme,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              for (final it in items.take(3)) ...[
                Text('· ${it.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 4),
              ],
              Text(
                  settings.tr('briefing.itemsCount', {'n': items.length}),
                  style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.55))),
            ],
          ),
        ),
      ),
    );
  }
}

/// 早报详情：长文阅读，字号跟随设置；按分类分节；可收藏、删除单条。
class BriefingDetailPage extends StatelessWidget {
  final Briefing briefing;
  const BriefingDetailPage({super.key, required this.briefing});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = context.watch<AppSettings>();
    final lang = settings.effectiveLanguage;
    final scale = settings.fontScale;
    final sections = <String, List<NewsItem>>{};
    for (final it in briefing.items) {
      sections.putIfAbsent(it.categoryZh, () => []).add(it);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(settings.tr('briefing.detailTitle', {'date': briefing.date})),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'delete') {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: Text(settings.tr('briefing.deleteTitle')),
                    content: Text(settings.tr('briefing.deleteBody', {
                      'date': briefing.date,
                      'n': briefing.items.length,
                    })),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: Text(settings.tr('briefing.cancel'))),
                      TextButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: Text(settings.tr('briefing.delete'))),
                    ],
                  ),
                );
                if (ok == true) {
                  await state.deleteBriefing(briefing.date);
                  if (context.mounted) Navigator.of(context).pop();
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                  value: 'delete',
                  child: Text(settings.tr('briefing.deleteItem'))),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          Text(briefing.theme,
              style: TextStyle(
                  fontSize: 22 * scale, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
              settings.tr('briefing.subtitle', {
                'date': briefing.date,
                'weekday': weekdayName(lang, DateTime.parse(briefing.date).weekday),
              }),
              style: TextStyle(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6))),
          const SizedBox(height: 16),
          for (final entry in sections.entries) ...[
            _SectionHeader(label: entry.key),
            for (final item in entry.value)
              _NewsBlock(item: item, scale: scale),
          ],
          const SizedBox(height: 8),
          Text(settings.tr('briefing.trend'),
              style: TextStyle(
                  fontSize: 18 * scale, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final t in briefing.trendSummary)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('· $t',
                  style: TextStyle(fontSize: 15 * scale, height: 1.6)),
            ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    final icon = switch (label) {
      '储能' => Icons.battery_charging_full_outlined,
      '光伏' => Icons.wb_sunny_outlined,
      '风电' => Icons.air_outlined,
      _ => Icons.article_outlined,
    };
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.accent),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _NewsBlock extends StatelessWidget {
  final NewsItem item;
  final double scale;
  const _NewsBlock({required this.item, required this.scale});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = context.watch<AppSettings>();
    final isFav = state.favNews.contains(item.id);
    final secondary = Theme.of(context)
        .colorScheme
        .onSurface
        .withValues(alpha: 0.6);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.title,
                style: TextStyle(
                    fontSize: 16 * scale, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(item.body,
                style: TextStyle(fontSize: 15 * scale, height: 1.7)),
            const SizedBox(height: 10),
            Text(settings.tr('briefing.source', {'s': item.source}),
                style: TextStyle(fontSize: 12 * scale, color: secondary)),
            if (item.publishedAt.isNotEmpty)
              Text(
                  settings.tr('briefing.published', {'t': item.publishedAt}),
                  style:
                      TextStyle(fontSize: 12 * scale, color: secondary)),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  icon: Icon(isFav ? Icons.star : Icons.star_border,
                      color: isFav ? AppColors.accent : null),
                  tooltip: settings.tr(
                      isFav ? 'briefing.unfav' : 'briefing.fav'),
                  onPressed: () => state.toggleNewsFavorite(item.id),
                ),
                if (item.url.isNotEmpty)
                  TextButton.icon(
                    onPressed: () async {
                      final uri = Uri.tryParse(item.url);
                      if (uri != null &&
                          await canLaunchUrl(uri)) {
                        await launchUrl(uri,
                            mode: LaunchMode.externalApplication);
                      }
                    },
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: Text(settings.tr('briefing.originalLink')),
                  ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: settings.tr('briefing.deleteOne'),
                  onPressed: () async {
                    await state.deleteNews(item.id);
                    if (context.mounted) {
                      showSnack(context, settings.tr('briefing.deletedOne'));
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
