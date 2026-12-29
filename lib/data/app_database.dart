import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../domain/models.dart';

/// 本地数据库（sqflite）。Offline First：
/// - 首次启动从 assets 种子数据导入，之后增量更新绝不覆盖学习进度与收藏；
/// - 任何网络/同步失败都不影响启动与本地读取；
/// - 表结构：vocabulary / learning_records / news / settings。
class AppDatabase {
  static const _dbName = 'newsworld.db';
  static const _dbVersion = 1;

  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, _dbName),
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE vocabulary(
        id TEXT PRIMARY KEY, seq INTEGER NOT NULL UNIQUE, word TEXT NOT NULL,
        part_of_speech TEXT NOT NULL, phonetic_uk TEXT NOT NULL,
        phonetic_us TEXT NOT NULL, meaning_zh TEXT NOT NULL,
        meaning_en TEXT NOT NULL, examples_json TEXT NOT NULL,
        memory_tip TEXT NOT NULL, synonyms_json TEXT NOT NULL DEFAULT '[]',
        antonyms_json TEXT NOT NULL DEFAULT '[]',
        push_date TEXT, is_favorite INTEGER NOT NULL DEFAULT 0
      )''');
    await db.execute('''
      CREATE TABLE learning_records(
        word_id TEXT PRIMARY KEY REFERENCES vocabulary(id),
        review_count INTEGER NOT NULL DEFAULT 0,
        consecutive_known INTEGER NOT NULL DEFAULT 0,
        last_review_at TEXT, next_review_at TEXT,
        last_result TEXT, updated_at TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE news(
        id TEXT PRIMARY KEY, briefing_date TEXT NOT NULL,
        theme TEXT NOT NULL, category TEXT NOT NULL,
        category_zh TEXT NOT NULL, title TEXT NOT NULL,
        body TEXT NOT NULL, source TEXT NOT NULL,
        published_at TEXT NOT NULL, url TEXT NOT NULL,
        extra_urls_json TEXT NOT NULL DEFAULT '[]',
        trend_json TEXT NOT NULL DEFAULT '[]',
        is_favorite INTEGER NOT NULL DEFAULT 0,
        downloaded_at TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE settings(
        key TEXT PRIMARY KEY, value TEXT NOT NULL
      )''');
    await _seed(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // v1 只有一个版本；后续升级只做 ADD COLUMN，绝不 DROP 表。
  }

  Future<void> _seed(Database db) async {
    // 词库拆成 3 个 part 文件：单个 words.json 301KB，超 GitHub 单文件
    // 接口 128KB 命令行参数上限，无法上传；内容与顺序与原文件完全一致。
    final words = <WordEntry>[];
    for (final part in ['words-1', 'words-2', 'words-3']) {
      late final String raw;
      try {
        raw = await rootBundle.loadString('assets/data/$part.json');
      } catch (e) {
        throw StateError('种子数据 $part.json 加载失败：$e');
      }
      words.addAll((jsonDecode(raw) as List)
          .map((e) => WordEntry.fromJson(e as Map<String, dynamic>)));
    }
    late final String briefRaw;
    try {
      briefRaw = await rootBundle.loadString('assets/data/briefings.json');
    } catch (e) {
      throw StateError('种子数据 briefings.json 加载失败：$e');
    }
    final briefings = (jsonDecode(briefRaw) as List)
        .map((e) => Briefing.fromJson(e as Map<String, dynamic>))
        .toList();
    await db.transaction((txn) async {
      for (final w in words) {
        await txn.insert('vocabulary', _wordRow(w),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      for (final b in briefings) {
        for (final it in b.items) {
          await txn.insert('news', _newsRow(b, it),
              conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    });
  }

  static Map<String, dynamic> _wordRow(WordEntry w) => {
        'id': w.id,
        'seq': w.seq,
        'word': w.word,
        'part_of_speech': w.partOfSpeech,
        'phonetic_uk': w.phoneticUk,
        'phonetic_us': w.phoneticUs,
        'meaning_zh': w.meaningZh,
        'meaning_en': w.meaningEn,
        'examples_json':
            jsonEncode(w.examples.map((e) => e.toJson()).toList()),
        'memory_tip': w.memoryTip,
        'synonyms_json': jsonEncode(w.synonyms),
        'antonyms_json': jsonEncode(w.antonyms),
        'push_date': w.pushDate,
      };

  static Map<String, dynamic> _newsRow(Briefing b, NewsItem it) => {
        'id': it.id,
        'briefing_date': b.date,
        'theme': b.theme,
        'category': it.category,
        'category_zh': it.categoryZh,
        'title': it.title,
        'body': it.body,
        'source': it.source,
        'published_at': it.publishedAt,
        'url': it.url,
        'extra_urls_json': jsonEncode(it.extraUrls),
        'trend_json': jsonEncode(b.trendSummary),
        'downloaded_at': DateTime.now().toIso8601String(),
      };

  // ---- 增量同步：只插入不存在的 id，绝不 UPDATE 已有行的学习/收藏字段 ----
  Future<({int wordsAdded, int newsAdded})> applySync(
      SyncPayload payload) async {
    final database = await db;
    var wordsAdded = 0;
    var newsAdded = 0;
    await database.transaction((txn) async {
      for (final w in payload.words) {
        final n = await txn.insert('vocabulary', _wordRow(w),
            conflictAlgorithm: ConflictAlgorithm.ignore);
        if (n > 0) wordsAdded++;
      }
      for (final b in payload.briefings) {
        for (final it in b.items) {
          final n = await txn.insert('news', _newsRow(b, it),
              conflictAlgorithm: ConflictAlgorithm.ignore);
          if (n > 0) newsAdded++;
        }
      }
    });
    return (wordsAdded: wordsAdded, newsAdded: newsAdded);
  }

  // ---- 查询 ----
  Future<List<WordEntry>> allWords() async {
    final database = await db;
    final rows =
        await database.query('vocabulary', orderBy: 'seq ASC');
    return rows.map(_wordFromRow).toList();
  }

  Future<WordEntry?> wordBySeq(int seq) async {
    final database = await db;
    final rows = await database.query('vocabulary',
        where: 'seq = ?', whereArgs: [seq], limit: 1);
    return rows.isEmpty ? null : _wordFromRow(rows.first);
  }

  Future<WordEntry?> wordById(String id) async {
    final database = await db;
    final rows = await database.query('vocabulary',
        where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : _wordFromRow(rows.first);
  }

  static WordEntry _wordFromRow(Map<String, dynamic> r) => WordEntry(
        id: r['id'] as String,
        seq: r['seq'] as int,
        word: r['word'] as String,
        partOfSpeech: r['part_of_speech'] as String,
        phoneticUk: r['phonetic_uk'] as String,
        phoneticUs: r['phonetic_us'] as String,
        meaningZh: r['meaning_zh'] as String,
        meaningEn: r['meaning_en'] as String,
        examples: (jsonDecode(r['examples_json'] as String) as List)
            .map((e) => WordExample.fromJson(e as Map<String, dynamic>))
            .toList(),
        memoryTip: r['memory_tip'] as String,
        synonyms:
            (jsonDecode(r['synonyms_json'] as String) as List).cast<String>(),
        antonyms:
            (jsonDecode(r['antonyms_json'] as String) as List).cast<String>(),
        pushDate: r['push_date'] as String?,
      );

  Future<Set<String>> favoriteWordIds() async {
    final database = await db;
    final rows = await database
        .query('vocabulary', columns: ['id'], where: 'is_favorite = 1');
    return rows.map((r) => r['id'] as String).toSet();
  }

  Future<void> setWordFavorite(String id, bool fav) async {
    final database = await db;
    await database.update('vocabulary', {'is_favorite': fav ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  /// 学习记录：key 为 word id。
  Future<Map<String, Map<String, dynamic>>> allLearningRecords() async {
    final database = await db;
    final rows = await database.query('learning_records');
    return {
      for (final r in rows) r['word_id'] as String: Map<String, dynamic>.from(r)
    };
  }

  Future<void> recordReview({
    required String wordId,
    required bool known,
    required DateTime now,
  }) async {
    final database = await db;
    final rows = await database.query('learning_records',
        where: 'word_id = ?', whereArgs: [wordId], limit: 1);
    final prevCount =
        rows.isEmpty ? 0 : (rows.first['consecutive_known'] as int? ?? 0);
    final prevReviews =
        rows.isEmpty ? 0 : (rows.first['review_count'] as int? ?? 0);
    final (intervalDays, nextCount) = Sm2.next(known, prevCount);
    final next = now.add(Duration(days: intervalDays));
    await database.insert(
      'learning_records',
      {
        'word_id': wordId,
        'review_count': prevReviews + 1,
        'consecutive_known': nextCount,
        'last_review_at': now.toIso8601String(),
        'next_review_at': next.toIso8601String(),
        'last_result': known ? 'known' : 'unknown',
        'updated_at': now.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Briefing>> allBriefings() async {
    final database = await db;
    final rows = await database.query('news', orderBy: 'briefing_date DESC');
    final byDate = <String, List<NewsItem>>{};
    final themes = <String, String>{};
    final trends = <String, List<String>>{};
    for (final r in rows) {
      final date = r['briefing_date'] as String;
      byDate.putIfAbsent(date, () => []).add(_newsFromRow(r));
      themes[date] = r['theme'] as String? ?? '';
      trends[date] =
          (jsonDecode(r['trend_json'] as String? ?? '[]') as List)
              .cast<String>();
    }
    final dates = byDate.keys.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final d in dates)
        Briefing(
          id: d,
          date: d,
          theme: themes[d] ?? '',
          trendSummary: trends[d] ?? const [],
          items: byDate[d] ?? const [],
        )
    ];
  }

  // 行解析全部容错：某字段为空也不应让整期早报读不出来（真机上曾因此整卡崩溃）。
  static NewsItem _newsFromRow(Map<String, dynamic> r) => NewsItem(
        id: r['id'] as String,
        category: r['category'] as String? ?? '',
        categoryZh: r['category_zh'] as String? ?? '',
        title: r['title'] as String? ?? '',
        body: r['body'] as String? ?? '',
        source: r['source'] as String? ?? '',
        publishedAt: r['published_at'] as String? ?? '',
        url: r['url'] as String? ?? '',
        extraUrls:
            (jsonDecode(r['extra_urls_json'] as String? ?? '[]') as List)
                .cast<String>(),
      );

  Future<Set<String>> favoriteNewsIds() async {
    final database = await db;
    final rows = await database
        .query('news', columns: ['id'], where: 'is_favorite = 1');
    return rows.map((r) => r['id'] as String).toSet();
  }

  Future<void> setNewsFavorite(String id, bool fav) async {
    final database = await db;
    await database.update('news', {'is_favorite': fav ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteNews(String id) async {
    final database = await db;
    await database.delete('news', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteBriefing(String date) async {
    final database = await db;
    await database.delete('news',
        where: 'briefing_date = ?', whereArgs: [date]);
  }

  Future<int> countWords() async {
    final database = await db;
    return Sqflite.firstIntValue(
            await database.rawQuery('SELECT COUNT(*) FROM vocabulary')) ??
        0;
  }

  Future<int> countNews() async {
    final database = await db;
    return Sqflite.firstIntValue(
            await database.rawQuery('SELECT COUNT(*) FROM news')) ??
        0;
  }

  Future<String?> getSetting(String key) async {
    final database = await db;
    final rows = await database
        .query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final database = await db;
    await database.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// 备份：导出全部单词（含学习记录与收藏）与新闻为一个 JSON。
  Future<Map<String, dynamic>> exportBackup() async {
    final database = await db;
    final words = await database.query('vocabulary', orderBy: 'seq ASC');
    final records = await database.query('learning_records');
    final news = await database.query('news', orderBy: 'briefing_date DESC');
    final settings = await database.query('settings');
    return {
      'format': 'newsworld-backup',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'vocabulary': words,
      'learning_records': records,
      'news': news,
      'settings': settings,
    };
  }

  /// 恢复：先校验格式与主键，再整体替换（事务内完成，失败不丢旧数据）。
  Future<void> importBackup(Map<String, dynamic> data) async {
    if (data['format'] != 'newsworld-backup' ||
        data['vocabulary'] is! List ||
        data['news'] is! List) {
      // 哨兵消息：调用方（设置页）据此显示本地化文案，不直接展示给用户。
      throw const FormatException('INVALID_BACKUP');
    }
    final database = await db;
    await database.transaction((txn) async {
      await txn.delete('vocabulary');
      await txn.delete('learning_records');
      await txn.delete('news');
      await txn.delete('settings');
      for (final row in (data['vocabulary'] as List)) {
        await txn.insert(
            'vocabulary', Map<String, dynamic>.from(row as Map));
      }
      for (final row in (data['learning_records'] as List? ?? [])) {
        await txn.insert(
            'learning_records', Map<String, dynamic>.from(row as Map));
      }
      for (final row in (data['news'] as List)) {
        await txn.insert('news', Map<String, dynamic>.from(row as Map));
      }
      for (final row in (data['settings'] as List? ?? [])) {
        await txn.insert(
            'settings', Map<String, dynamic>.from(row as Map));
      }
    });
  }
}
