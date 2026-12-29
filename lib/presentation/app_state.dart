import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../domain/models.dart';
import '../services/sync_service.dart';
import '../services/tts_service.dart';

/// 全局应用状态：数据库、词库、早报、学习记录、收藏、网络状态。
/// 启动时只读本地数据库，绝不等待网络。
class AppState extends ChangeNotifier {
  AppState(this.db)
      : sync = SyncService(db),
        tts = TtsService();

  final AppDatabase db;
  final SyncService sync;
  final TtsService tts;

  bool ready = false;
  /// 启动失败时这里有原因（例如种子数据读不到、数据库打不开）。
  /// 为空表示启动正常。界面据此显示错误页而不是一直空白。
  String? startupError;
  List<WordEntry> words = [];
  List<Briefing> briefings = [];
  Map<String, Map<String, dynamic>> records = {};
  Set<String> favWords = {};
  Set<String> favNews = {};
  bool online = false;
  String? lastSyncAt;

  Future<void> init() async {
    // 数据库初始化失败时不要让 main() 卡死在 runApp 之前（那会一直灰屏），
    // 而是记下原因、照常进界面显示错误页。
    try {
      await db.db; // 触发建库 + 种子导入
      await refreshAll();
    } catch (e) {
      startupError = '数据库初始化失败：$e';
      ready = true;
      notifyListeners();
      return;
    }
    await tts.init();
    await _checkOnline();
    try {
      lastSyncAt = await sync.lastSyncAt;
    } catch (_) {}
    ready = true;
    notifyListeners();
  }

  /// 后台启动超时等情况下由 main() 调用：显示错误页而不是一直转圈。
  void markStartupFailed(String message) {
    startupError = message;
    ready = true;
    notifyListeners();
  }

  /// 错误页上的“重试”：重新走一遍初始化。
  Future<void> retryInit() async {
    startupError = null;
    ready = false;
    notifyListeners();
    await init();
  }

  Future<void> _checkOnline() async {
    try {
      final r = await Connectivity().checkConnectivity();
      online = r.any((e) => e != ConnectivityResult.none);
    } catch (_) {
      online = false;
    }
  }

  Future<void> refreshOnline() async {
    await _checkOnline();
    notifyListeners();
  }

  Future<void> refreshAll() async {
    words = await db.allWords();
    briefings = await db.allBriefings();
    records = await db.allLearningRecords();
    favWords = await db.favoriteWordIds();
    favNews = await db.favoriteNewsIds();
    notifyListeners();
  }

  WordEntry? get todayWord {
    final seq = todayWordSeq(DateTime.now());
    if (words.isEmpty) return null;
    return words.firstWhere((w) => w.seq == seq,
        orElse: () => words.last);
  }

  Briefing? get todayBriefing => briefings.isEmpty ? null : briefings.first;

  LearnStatus statusOf(String wordId) {
    final r = records[wordId];
    if (r == null) return LearnStatus.fresh;
    return Sm2.statusFor(
      reviewCount: (r['review_count'] as int? ?? 0),
      consecutiveKnown: (r['consecutive_known'] as int? ?? 0),
      nextReviewAt: r['next_review_at'] == null
          ? null
          : DateTime.tryParse(r['next_review_at'] as String),
      now: DateTime.now(),
    );
  }

  int get masteredCount =>
      words.where((w) => statusOf(w.id) == LearnStatus.mastered).length;

  int get dueCount =>
      words.where((w) => statusOf(w.id) == LearnStatus.review).length;

  int get todayLearnedCount {
    final today = DateTime.now();
    var n = 0;
    for (final r in records.values) {
      final last = r['last_review_at'] as String?;
      if (last == null) continue;
      final d = DateTime.tryParse(last);
      if (d != null &&
          d.year == today.year &&
          d.month == today.month &&
          d.day == today.day) {
        n++;
      }
    }
    return n;
  }

  /// 待复习队列：已到复习时间的词，按下次复习时间排序。
  List<WordEntry> get dueWords {
    final list =
        words.where((w) => statusOf(w.id) == LearnStatus.review).toList();
    list.sort((a, b) {
      final ra = records[a.id]?['next_review_at'] as String? ?? '';
      final rb = records[b.id]?['next_review_at'] as String? ?? '';
      return ra.compareTo(rb);
    });
    return list;
  }

  Future<void> toggleWordFavorite(String id) async {
    final fav = !favWords.contains(id);
    await db.setWordFavorite(id, fav);
    fav ? favWords.add(id) : favWords.remove(id);
    notifyListeners();
  }

  Future<void> toggleNewsFavorite(String id) async {
    final fav = !favNews.contains(id);
    await db.setNewsFavorite(id, fav);
    fav ? favNews.add(id) : favNews.remove(id);
    notifyListeners();
  }

  Future<void> reviewWord(String wordId, bool known) async {
    await db.recordReview(
        wordId: wordId, known: known, now: DateTime.now());
    records = await db.allLearningRecords();
    notifyListeners();
  }

  Future<void> deleteNews(String id) async {
    await db.deleteNews(id);
    briefings = await db.allBriefings();
    favNews.remove(id);
    notifyListeners();
  }

  Future<void> deleteBriefing(String date) async {
    await db.deleteBriefing(date);
    briefings = await db.allBriefings();
    notifyListeners();
  }

  Future<SyncResult> runSyncFromUrl() async {
    final r = await sync.syncFromUrl();
    if (r.ok) {
      await refreshAll();
      lastSyncAt = await sync.lastSyncAt;
    }
    await refreshOnline();
    notifyListeners();
    return r;
  }

  Future<SyncResult> runSyncFromFile() async {
    final r = await sync.syncFromFile();
    if (r.ok) {
      await refreshAll();
      lastSyncAt = await sync.lastSyncAt;
    }
    notifyListeners();
    return r;
  }
}
