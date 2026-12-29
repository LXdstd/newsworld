// NewsWorld 领域模型。纯 Dart，不依赖 Flutter，便于单元测试。

/// 学习状态：new 新词 / learning 学习中 / review 待复习 / mastered 已掌握。
enum LearnStatus { fresh, learning, review, mastered }

LearnStatus learnStatusFromString(String s) =>
    LearnStatus.values.firstWhere((e) => e.name == s,
        orElse: () => LearnStatus.fresh);

class WordExample {
  final String en;
  final String zh;
  const WordExample({required this.en, required this.zh});

  factory WordExample.fromJson(Map<String, dynamic> j) =>
      WordExample(en: j['en'] as String, zh: j['zh'] as String);
  Map<String, dynamic> toJson() => {'en': en, 'zh': zh};
}

class WordEntry {
  final String id; // = word 本身，小写英文，同步去重键
  final int seq; // 推送顺序 1..287；2026-12-29 为第 110 词
  final String word;
  final String partOfSpeech;
  final String phoneticUk;
  final String phoneticUs;
  final String meaningZh;
  final String meaningEn;
  final List<WordExample> examples; // 固定 3 条
  final String memoryTip;
  final List<String> synonyms;
  final List<String> antonyms;
  final String? pushDate; // 每词一天：seq 1 = 2026-09-11，依次顺延（与单词推送空间一致）

  const WordEntry({
    required this.id,
    required this.seq,
    required this.word,
    required this.partOfSpeech,
    required this.phoneticUk,
    required this.phoneticUs,
    required this.meaningZh,
    required this.meaningEn,
    required this.examples,
    required this.memoryTip,
    this.synonyms = const [],
    this.antonyms = const [],
    this.pushDate,
  });

  factory WordEntry.fromJson(Map<String, dynamic> j) => WordEntry(
        id: j['id'] as String,
        seq: j['seq'] as int,
        word: j['word'] as String,
        partOfSpeech: j['part_of_speech'] as String,
        phoneticUk: j['phonetic_uk'] as String,
        phoneticUs: j['phonetic_us'] as String,
        meaningZh: j['meaning_zh'] as String,
        meaningEn: j['meaning_en'] as String,
        examples: (j['examples'] as List)
            .map((e) => WordExample.fromJson(e as Map<String, dynamic>))
            .toList(),
        memoryTip: j['memory_tip'] as String,
        synonyms: (j['synonyms'] as List? ?? []).cast<String>(),
        antonyms: (j['antonyms'] as List? ?? []).cast<String>(),
        pushDate: j['push_date'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'seq': seq,
        'word': word,
        'part_of_speech': partOfSpeech,
        'phonetic_uk': phoneticUk,
        'phonetic_us': phoneticUs,
        'meaning_zh': meaningZh,
        'meaning_en': meaningEn,
        'examples': examples.map((e) => e.toJson()).toList(),
        'memory_tip': memoryTip,
        'synonyms': synonyms,
        'antonyms': antonyms,
        'push_date': pushDate,
      };
}

/// 按推送日历算今日单词序号：2026-12-29 为第 110 词，之后每天 +1。
/// 287 词跑完后停在第 287 词（不再循环，避免把“已学完”伪装成新词）。
int todayWordSeq(DateTime now) {
  final base = DateTime(2026, 12, 29);
  final today = DateTime(now.year, now.month, now.day);
  final seq = 110 + today.difference(base).inDays;
  return seq.clamp(1, 287);
}

class NewsItem {
  final String id; // "<date>-<n>"
  final String category; // storage / solar / wind
  final String categoryZh; // 储能 / 光伏 / 风电
  final String title;
  final String body; // 正文要点，全文存本地，不是只存链接
  final String source;
  final String publishedAt;
  final String url;
  final List<String> extraUrls;

  const NewsItem({
    required this.id,
    required this.category,
    required this.categoryZh,
    required this.title,
    required this.body,
    required this.source,
    required this.publishedAt,
    required this.url,
    this.extraUrls = const [],
  });

  factory NewsItem.fromJson(Map<String, dynamic> j) => NewsItem(
        id: j['id'] as String,
        category: j['category'] as String,
        categoryZh: j['category_zh'] as String,
        title: j['title'] as String,
        body: j['body'] as String,
        source: j['source'] as String,
        publishedAt: j['published_at'] as String? ?? '',
        url: j['url'] as String? ?? '',
        extraUrls: (j['extra_urls'] as List? ?? []).cast<String>(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'category_zh': categoryZh,
        'title': title,
        'body': body,
        'source': source,
        'published_at': publishedAt,
        'url': url,
        'extra_urls': extraUrls,
      };
}

class Briefing {
  final String id; // = date, 如 2026-12-29
  final String date;
  final String theme;
  final List<String> trendSummary;
  final List<NewsItem> items;

  const Briefing({
    required this.id,
    required this.date,
    required this.theme,
    required this.trendSummary,
    required this.items,
  });

  factory Briefing.fromJson(Map<String, dynamic> j) => Briefing(
        id: j['id'] as String,
        date: j['date'] as String,
        theme: j['theme'] as String,
        trendSummary: (j['trend_summary'] as List).cast<String>(),
        items: (j['items'] as List)
            .map((e) => NewsItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'theme': theme,
        'trend_summary': trendSummary,
        'items': items.map((e) => e.toJson()).toList(),
      };
}

/// 简化版 SM-2 间隔重复：认识则间隔拉长（1→3→7→15→30 天），
/// 不认识则回到 1 天；连续认识 4 次以上视为已掌握。
class Sm2 {
  static const List<int> intervals = [1, 3, 7, 15, 30];

  /// 返回 (下次复习间隔天数, 新的连续认识次数)。
  static (int, int) next(bool known, int consecutiveKnown) {
    if (!known) return (1, 0);
    final nextCount = consecutiveKnown + 1;
    final idx = (nextCount - 1).clamp(0, intervals.length - 1);
    return (intervals[idx], nextCount);
  }

  static LearnStatus statusFor({
    required int reviewCount,
    required int consecutiveKnown,
    required DateTime? nextReviewAt,
    required DateTime now,
  }) {
    if (consecutiveKnown >= 4) return LearnStatus.mastered;
    if (reviewCount == 0) return LearnStatus.fresh;
    if (nextReviewAt != null && !nextReviewAt.isAfter(now)) {
      return LearnStatus.review;
    }
    return LearnStatus.learning;
  }
}

/// 同步文件格式（见 docs/sync-format.md）。
/// 按 id 去重：已存在的词/早报不重复插入；学习进度与收藏绝不被覆盖。
class SyncPayload {
  final int version;
  final String generatedAt;
  final List<WordEntry> words;
  final List<Briefing> briefings;

  const SyncPayload({
    required this.version,
    required this.generatedAt,
    required this.words,
    required this.briefings,
  });

  factory SyncPayload.fromJson(Map<String, dynamic> j) => SyncPayload(
        version: j['version'] as int? ?? 1,
        generatedAt: j['generated_at'] as String? ?? '',
        words: (j['words'] as List? ?? [])
            .map((e) => WordEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        briefings: (j['briefings'] as List? ?? [])
            .map((e) => Briefing.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'version': version,
        'generated_at': generatedAt,
        'words': words.map((w) => w.toJson()).toList(),
        'briefings': briefings.map((b) => b.toJson()).toList(),
      };
}
