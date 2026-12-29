import 'package:flutter_test/flutter_test.dart';
import 'package:newsworld/domain/models.dart';

/// SM-2 简化版间隔重复 + 同步去重逻辑的单元测试（纯 Dart，不碰数据库）。
void main() {
  group('Sm2', () {
    test('认识则间隔拉长：1 -> 3 -> 7 -> 15 -> 30 天', () {
      expect(Sm2.next(true, 0), (1, 1));
      expect(Sm2.next(true, 1), (3, 2));
      expect(Sm2.next(true, 2), (7, 3));
      expect(Sm2.next(true, 3), (15, 4));
      expect(Sm2.next(true, 4), (30, 5));
      expect(Sm2.next(true, 10), (30, 11)); // 封顶 30 天
    });

    test('不认识则回到 1 天、连续认识清零', () {
      expect(Sm2.next(false, 3), (1, 0));
    });

    test('状态判定：新词 / 学习中 / 待复习 / 已掌握', () {
      final now = DateTime(2026, 12, 29);
      expect(
          Sm2.statusFor(
              reviewCount: 0,
              consecutiveKnown: 0,
              nextReviewAt: null,
              now: now),
          LearnStatus.fresh);
      expect(
          Sm2.statusFor(
              reviewCount: 1,
              consecutiveKnown: 1,
              nextReviewAt: now.add(const Duration(days: 2)),
              now: now),
          LearnStatus.learning);
      expect(
          Sm2.statusFor(
              reviewCount: 2,
              consecutiveKnown: 2,
              nextReviewAt: now.subtract(const Duration(hours: 1)),
              now: now),
          LearnStatus.review);
      expect(
          Sm2.statusFor(
              reviewCount: 5,
              consecutiveKnown: 4,
              nextReviewAt: now.add(const Duration(days: 30)),
              now: now),
          LearnStatus.mastered);
    });
  });

  group('SyncPayload', () {
    test('解析 updates.json：空列表、缺字段都不崩', () {
      final p = SyncPayload.fromJson({});
      expect(p.version, 1);
      expect(p.words, isEmpty);
      expect(p.briefings, isEmpty);

      final p2 = SyncPayload.fromJson({
        'version': 2,
        'generated_at': '2026-12-30T07:30:00+08:00',
        'words': [
          {
            'id': 'humidity',
            'seq': 111,
            'word': 'humidity',
            'part_of_speech': 'n.',
            'phonetic_uk': '/hjuːˈmɪdəti/',
            'phonetic_us': '/hjuːˈmɪdəti/',
            'meaning_zh': '湿度；潮湿',
            'meaning_en': 'the amount of water in the air',
            'examples': [
              {'en': 'The humidity is high today.', 'zh': '今天湿度很高。'},
              {'en': 'High humidity makes the heat worse.', 'zh': '高湿度让闷热更难受。'},
              {'en': 'The room needs lower humidity.', 'zh': '这个房间需要降低湿度。'},
            ],
            'memory_tip': 'humid（潮湿的）+ -ity → 湿度。',
            'synonyms': [],
            'antonyms': [],
            'push_date': '2026-12-30',
          }
        ],
        'briefings': [
          {
            'id': '2026-12-30',
            'date': '2026-12-30',
            'theme': '测试主题',
            'trend_summary': ['趋势一'],
            'items': [
              {
                'id': '2026-12-30-1',
                'category': 'storage',
                'category_zh': '储能',
                'title': '测试标题',
                'body': '测试正文',
                'source': '测试来源',
                'published_at': '2026-12-30',
                'url': 'https://example.com/a',
                'extra_urls': [],
              }
            ],
          }
        ],
      });
      expect(p2.words.length, 1);
      expect(p2.words.first.seq, 111);
      expect(p2.briefings.length, 1);
      expect(p2.briefings.first.items.length, 1);
    });

    test('往返序列化不丢字段', () {
      final p = SyncPayload.fromJson({
        'version': 1,
        'generated_at': 'x',
        'words': [],
        'briefings': [],
      });
      final again = SyncPayload.fromJson(p.toJson());
      expect(again.version, 1);
      expect(again.generatedAt, 'x');
    });
  });
}
