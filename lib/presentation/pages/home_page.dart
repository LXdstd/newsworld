import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models.dart';
import '../app_state.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'briefing_page.dart';
import 'settings_page.dart';
import 'words_page.dart';

/// 首页：日期问候、今日单词、今日早报、学习进度、同步状态。
/// 离线时照常展示本地内容，只显示“离线 · 最后同步时间”，不弹窗报错。
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = context.watch<AppSettings>();
    final lang = settings.effectiveLanguage;
    final now = DateTime.now();
    final today = state.todayWord;
    final briefing = state.todayBriefing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('NewsWorld',
            style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: settings.tr('settings.tooltip'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await state.refreshOnline();
          if (state.online) {
            final r = await state.runSyncFromUrl();
            if (context.mounted) {
              showSnack(context, r.messageFor(lang));
            }
          }
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              pagePadding, 4, pagePadding, 24),
          children: [
            Text(
              formatFullDate(lang, now),
              style: TextStyle(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6)),
            ),
            const SizedBox(height: 4),
            Text(settings.tr('home.greeting', {'g': greetingFor(lang, now.hour)}),
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 10),
            _SyncBanner(state: state),
            SectionTitle(settings.tr('home.todayWord')),
            if (today == null)
              Card(child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(settings.tr('home.loadingWords')),
              ))
            else
              _TodayWordCard(word: today, state: state),
            SectionTitle(settings.tr('home.recentWords')),
            _RecentWordsCard(state: state),
            SectionTitle(settings.tr('home.todayBriefing'),
                trailing: const _BriefingLink()),
            if (briefing == null)
              Card(child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(settings.tr('home.noBriefing')),
              ))
            else
              _TodayBriefingCard(briefing: briefing),
            SectionTitle(settings.tr('home.progress')),
            _ProgressCard(state: state),
          ],
        ),
      ),
    );
  }
}

class _BriefingLink extends StatelessWidget {
  const _BriefingLink();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    return TextButton(
      onPressed: () {
        // 首页在底部导航的壳里；用默认 tab 切换需要 MainShell 暴露回调，
        // 这里直接推一个独立的早报列表页，同样可读全文。
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const BriefingListPage()),
        );
      },
      child: Text(settings.tr('home.allBriefings')),
    );
  }
}

class _SyncBanner extends StatelessWidget {
  final AppState state;
  const _SyncBanner({required this.state});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final lang = settings.effectiveLanguage;
    final last = state.lastSyncAt;
    final lastText = last == null
        ? settings.tr('sync.lastNever')
        : settings.tr('sync.lastAt', {
            'time': formatSyncTime(lang, DateTime.tryParse(last) ?? DateTime.now()),
          });
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            state.online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
            size: 18,
            color: state.online
                ? AppColors.accent
                : Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              settings.tr(state.online ? 'sync.online' : 'sync.offline',
                  {'last': lastText}),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          if (state.online)
            TextButton(
              onPressed: () async {
                final r = await state.runSyncFromUrl();
                if (context.mounted) {
                  showSnack(context, r.messageFor(lang));
                }
              },
              child: Text(settings.tr('sync.sync')),
            ),
        ],
      ),
    );
  }
}

class _TodayWordCard extends StatelessWidget {
  final WordEntry word;
  final AppState state;
  const _TodayWordCard({required this.word, required this.state});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final lang = settings.effectiveLanguage;
    final status = state.statusOf(word.id);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => WordDetailPage(word: word)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(settings.tr('home.wordSeq', {'seq': word.seq}),
                      style: const TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor(context, status)
                          .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(statusLabel(lang, status),
                        style: TextStyle(
                            fontSize: 12,
                            color: statusColor(context, status))),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(word.word,
                  style: Theme.of(context).textTheme.displayLarge),
              Text(
                  settings.tr('detail.phoneticLine', {
                    'uk': word.phoneticUk,
                    'us': word.phoneticUs,
                  }),
                  style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6))),
              const SizedBox(height: 8),
              Text('${word.partOfSpeech}  ${word.meaningZh}',
                  style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 8),
              Text(word.examples.first.en,
                  style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.75))),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await state.tts.speak(word.word);
                      if (!ok && context.mounted) {
                        showSnack(context,
                            settings.tr('home.ttsUnavailable'));
                      }
                    },
                    icon: const Icon(Icons.volume_up_outlined, size: 18),
                    label: Text(settings.tr('home.ttsLabel')),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => LearnPage(startSeq: word.seq)),
                    ),
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent),
                    child: Text(settings.tr('home.startLearning')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 最近单词：今日单词往前 7 天（含今天），一行一个，点开看详情。
/// 首页不只剩一张今日卡，往回翻的词也能直接看到。
class _RecentWordsCard extends StatelessWidget {
  final AppState state;
  const _RecentWordsCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final lang = settings.effectiveLanguage;
    final todaySeq = todayWordSeq(DateTime.now());
    final recent = state.words
        .where((w) => w.seq <= todaySeq && w.seq > todaySeq - 7)
        .toList()
      ..sort((a, b) => b.seq.compareTo(a.seq));
    if (recent.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < recent.length; i++) ...[
            ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
              title: Text(recent[i].word,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                  '${recent[i].partOfSpeech}  ${recent[i].meaningZh}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              trailing: Text(
                  statusLabel(lang, state.statusOf(recent[i].id)),
                  style: TextStyle(
                      fontSize: 12,
                      color: statusColor(context, state.statusOf(recent[i].id)))),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => WordDetailPage(word: recent[i])),
              ),
            ),
            if (i < recent.length - 1)
              const Divider(height: 1, indent: 18, endIndent: 18),
          ],
        ],
      ),
    );
  }
}

class _TodayBriefingCard extends StatelessWidget {
  final Briefing briefing;
  const _TodayBriefingCard({required this.briefing});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final lang = settings.effectiveLanguage;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => BriefingDetailPage(briefing: briefing)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  // 日期解析失败时直接显示原字符串，整张卡不因此崩掉。
                  switch (DateTime.tryParse(briefing.date)) {
                    null => briefing.date,
                    final d => formatDateWithWeekday(lang, d),
                  },
                  style: const TextStyle(
                      color: AppColors.accent, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(briefing.theme,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              for (final item in briefing.items.take(3)) ...[
                Text('· ${item.title}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 6),
              ],
              Text(
                  settings.tr('home.itemsCount',
                      {'n': briefing.items.length}),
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

class _ProgressCard extends StatelessWidget {
  final AppState state;
  const _ProgressCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final cells = [
      (settings.tr('home.progressToday'),
          settings.tr('home.countWords', {'n': state.todayLearnedCount})),
      (settings.tr('home.progressMastered'),
          '${state.masteredCount} / ${state.words.length}'),
      (settings.tr('home.progressDue'),
          settings.tr('home.countWords', {'n': state.dueCount})),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            for (var i = 0; i < cells.length; i++) ...[
              Expanded(
                child: Column(
                  children: [
                    Text(cells[i].$2,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge),
                    const SizedBox(height: 4),
                    Text(cells[i].$1,
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.6))),
                  ],
                ),
              ),
              if (i < cells.length - 1)
                Container(
                    width: 1,
                    height: 36,
                    color: Theme.of(context).dividerColor),
            ],
          ],
        ),
      ),
    );
  }
}
