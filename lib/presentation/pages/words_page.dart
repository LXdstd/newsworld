import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models.dart';
import '../app_state.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 单词页：列表（搜索 / 字母排序 / 状态与收藏筛选）、详情、学习、复习。
class WordsPage extends StatefulWidget {
  const WordsPage({super.key});

  @override
  State<WordsPage> createState() => _WordsPageState();
}

class _WordsPageState extends State<WordsPage> {
  String query = '';
  String sort = 'seq'; // seq | alpha
  String filter = 'all'; // all | fresh | learning | review | mastered | fav

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = context.watch<AppSettings>();
    final lang = settings.effectiveLanguage;
    var list = state.words.where((w) {
      if (query.isNotEmpty &&
          !w.word.toLowerCase().contains(query.toLowerCase()) &&
          !w.meaningZh.contains(query)) {
        return false;
      }
      switch (filter) {
        case 'fav':
          return state.favWords.contains(w.id);
        case 'fresh':
        case 'learning':
        case 'review':
        case 'mastered':
          return state.statusOf(w.id) == learnStatusFromString(filter);
        default:
          return true;
      }
    }).toList();
    if (sort == 'alpha') {
      list.sort((a, b) => a.word.compareTo(b.word));
    } else {
      list.sort((a, b) => a.seq.compareTo(b.seq));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(settings.tr('words.title'),
            style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.school_outlined),
            tooltip: settings.tr('words.reviewTooltip', {'n': state.dueCount}),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ReviewPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.shuffle_outlined),
            tooltip: settings.tr('words.shuffleTooltip'),
            onPressed: () {
              if (state.words.isEmpty) return;
              final w = (state.words.toList()..shuffle()).first;
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => WordDetailPage(word: w)),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              // 与设置页同步地址输入框同理：关闭拼写检查，避免部分机型上的空值崩溃。
              spellCheckConfiguration:
                  const SpellCheckConfiguration.disabled(),
              decoration: InputDecoration(
                hintText: settings.tr('words.searchHint'),
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Theme.of(context).cardTheme.color,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                CategoryChip(
                    label: settings.tr('words.sortSeq'),
                    selected: sort == 'seq',
                    onTap: () => setState(() => sort = 'seq')),
                const SizedBox(width: 8),
                CategoryChip(
                    label: settings.tr('words.sortAlpha'),
                    selected: sort == 'alpha',
                    onTap: () => setState(() => sort = 'alpha')),
                const SizedBox(width: 8),
                for (final f in [
                  ('all', settings.tr('words.filterAll')),
                  ('fresh', settings.tr('words.filterFresh')),
                  ('learning', settings.tr('words.filterLearning')),
                  ('review', settings.tr('words.filterReview')),
                  ('mastered', settings.tr('words.filterMastered')),
                  ('fav', settings.tr('words.filterFav')),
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
          const SizedBox(height: 8),
          Expanded(
            child: list.isEmpty
                ? EmptyState(settings.tr('words.empty'))
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final w = list[i];
                      final status = state.statusOf(w.id);
                      return Card(
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          title: Text(w.word,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                          subtitle: Text(
                              '${w.phoneticUk}  ${w.partOfSpeech}  ${w.meaningZh}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(statusLabel(lang, status),
                                  style: TextStyle(
                                      fontSize: 12,
                                      color:
                                          statusColor(context, status))),
                              if (state.favWords.contains(w.id))
                                const Padding(
                                  padding: EdgeInsets.only(left: 6),
                                  child: Icon(Icons.star,
                                      size: 16, color: AppColors.accent),
                                ),
                            ],
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => WordDetailPage(word: w)),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) =>
                  LearnPage(startSeq: state.todayWord?.seq ?? 1)),
        ),
        backgroundColor: AppColors.accent,
        icon: const Icon(Icons.play_arrow),
        label: Text(settings.tr('words.learnToday')),
      ),
    );
  }
}

/// 单词详情：SliverAppBar，单词头上滑缩小钉顶；正文可继续滚动。
class WordDetailPage extends StatelessWidget {
  final WordEntry word;
  const WordDetailPage({super.key, required this.word});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = context.watch<AppSettings>();
    final lang = settings.effectiveLanguage;
    final isFav = state.favWords.contains(word.id);
    final status = state.statusOf(word.id);
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 150,
            title: Text(word.word),
            actions: [
              IconButton(
                icon: Icon(isFav ? Icons.star : Icons.star_border),
                tooltip: settings.tr(isFav ? 'words.unfav' : 'words.fav'),
                onPressed: () => state.toggleWordFavorite(word.id),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                padding:
                    const EdgeInsets.fromLTRB(18, 96, 18, 12),
                alignment: Alignment.bottomLeft,
                child: Text(
                  settings.tr('words.detailHeader', {
                    'seq': word.seq,
                    'status': statusLabel(lang, status),
                  }),
                  style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.65)),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              child: WordDetailBody(
                word: word,
                onSpeak: () async {
                  final ok = await state.tts.speak(word.word);
                  if (!ok && context.mounted) {
                    showSnack(context,
                        settings.tr('home.ttsUnavailable'));
                  }
                },
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await state.reviewWord(word.id, true);
                    if (context.mounted) {
                      showSnack(context, settings.tr('words.markedKnown'));
                    }
                  },
                  child: Text(settings.tr('words.known')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => LearnPage(startSeq: word.seq)),
                  ),
                  child: Text(settings.tr('words.enterLearn')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 学习模式：一次一词，释义分阶段显示，认识/不认识，上下一个，退出保存。
class LearnPage extends StatefulWidget {
  final int startSeq;
  const LearnPage({super.key, required this.startSeq});

  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> {
  late int _seq;
  bool _showMeaning = false;

  @override
  void initState() {
    super.initState();
    _seq = widget.startSeq.clamp(1, 287);
  }

  void _move(int delta) {
    setState(() {
      _seq = (_seq + delta).clamp(1, 287);
      _showMeaning = false;
    });
  }

  Future<void> _mark(AppState state, AppSettings settings, bool known) async {
    final word =
        state.words.firstWhere((w) => w.seq == _seq);
    await state.reviewWord(word.id, known);
    if (!mounted) return;
    showSnack(context, settings.tr(known ? 'words.knownSnack' : 'words.unknownSnack'));
    _move(1);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = context.watch<AppSettings>();
    final word = state.words.firstWhere((w) => w.seq == _seq,
        orElse: () => state.words.first);
    return Scaffold(
      appBar: AppBar(
        title: Text(settings.tr('words.studyOf', {'seq': _seq})),
        actions: [
          IconButton(
            icon: Icon(state.favWords.contains(word.id)
                ? Icons.star
                : Icons.star_border),
            tooltip: settings.tr(state.favWords.contains(word.id)
                ? 'words.unfav'
                : 'words.fav'),
            onPressed: () => state.toggleWordFavorite(word.id),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        children: [
          LinearProgressIndicator(
            value: _seq / 287,
            backgroundColor: Theme.of(context).dividerColor,
            color: AppColors.accent,
          ),
          const SizedBox(height: 20),
          WordDetailBody(
            word: word,
            showMeaning: _showMeaning,
            onSpeak: () async {
              final ok = await state.tts.speak(word.word);
              if (!ok && context.mounted) {
                showSnack(context, settings.tr('home.ttsUnavailable'));
              }
            },
          ),
          const SizedBox(height: 16),
          if (!_showMeaning)
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent),
              onPressed: () => setState(() => _showMeaning = true),
              child: Text(settings.tr('words.showMeaning')),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _seq > 1 ? () => _move(-1) : null,
                      child: Text(settings.tr('words.prev')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _seq < 287 ? () => _move(1) : null,
                      child: Text(settings.tr('words.next')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: Colors.orange.shade700),
                      onPressed: () => _mark(state, settings, false),
                      child: Text(settings.tr('words.unknown')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.accent),
                      onPressed: () => _mark(state, settings, true),
                      child: Text(settings.tr('words.known')),
                    ),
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

/// 复习页：只列出已到复习时间的词，逐个过一遍。
class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key});

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  int _index = 0;
  bool _showMeaning = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = context.watch<AppSettings>();
    final due = state.dueWords;
    if (due.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(settings.tr('words.reviewTitle'))),
        body: EmptyState(settings.tr('words.reviewEmpty')),
      );
    }
    final word = due[_index.clamp(0, due.length - 1)];
    return Scaffold(
      appBar: AppBar(
          title: Text(settings.tr('words.reviewOf',
              {'i': _index + 1, 'n': due.length}))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        children: [
          WordDetailBody(
            word: word,
            showMeaning: _showMeaning,
            onSpeak: () async {
              final ok = await state.tts.speak(word.word);
              if (!ok && context.mounted) {
                showSnack(context, settings.tr('home.ttsUnavailable'));
              }
            },
          ),
          const SizedBox(height: 16),
          if (!_showMeaning)
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent),
              onPressed: () => setState(() => _showMeaning = true),
              child: Text(settings.tr('words.showMeaning')),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: Colors.orange.shade700),
                  onPressed: () async {
                    await state.reviewWord(word.id, false);
                    setState(() {
                      _showMeaning = false;
                      if (_index >= due.length - 1) _index = 0;
                    });
                  },
                  child: Text(settings.tr('words.unknown')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent),
                  onPressed: () async {
                    await state.reviewWord(word.id, true);
                    setState(() {
                      _showMeaning = false;
                      if (_index >= due.length - 1) _index = 0;
                    });
                  },
                  child: Text(settings.tr('words.known')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
