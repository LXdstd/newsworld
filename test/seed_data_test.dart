import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:newsworld/domain/models.dart';

/// 种子数据校验：与 tools/validate_data.py 同一套断言，在 Dart 侧再跑一遍。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('words-1/2/3.json: 287 words, in order, no duplicates, complete fields',
      () async {
    // 词库拆成 3 个 part 文件（见 assets/data/），按顺序拼接。
    final list = <WordEntry>[];
    for (final part in ['words-1', 'words-2', 'words-3']) {
      final raw = await rootBundle.loadString('assets/data/$part.json');
      list.addAll((jsonDecode(raw) as List)
          .map((e) => WordEntry.fromJson(e as Map<String, dynamic>)));
    }
    expect(list.length, 287);
    expect(list.map((w) => w.word).toSet().length, 287);
    for (var i = 0; i < list.length; i++) {
      expect(list[i].seq, i + 1);
      expect(list[i].word, isNotEmpty);
      expect(list[i].phoneticUk, isNotEmpty);
      expect(list[i].phoneticUs, isNotEmpty);
      expect(list[i].meaningZh, isNotEmpty);
      expect(list[i].meaningEn, isNotEmpty);
      expect(list[i].memoryTip, isNotEmpty);
      expect(list[i].examples.length, 3);
      for (final ex in list[i].examples) {
        expect(ex.en, isNotEmpty);
        expect(ex.zh, isNotEmpty);
      }
    }
    // 108-110 与聊天推送一致
    expect(list[107].word, 'dilemma');
    expect(list[108].word, 'pragmatic');
    expect(list[109].word, 'reluctant');
    expect(list[109].meaningZh, '不情愿的；勉强的；迟疑的');
    expect(list[109].examples.first.en,
        'She was reluctant to admit that she had made a mistake.');
    expect(list[110].word, 'humidity');
  });

  test('todayWordSeq: 2026-12-29 is seq 110, +1 per day', () {
    expect(todayWordSeq(DateTime(2026, 12, 29)), 110);
    expect(todayWordSeq(DateTime(2026, 12, 30)), 111);
    expect(todayWordSeq(DateTime(2027, 1, 5)), 117);
    expect(todayWordSeq(DateTime(2026, 12, 28)), 109);
    expect(todayWordSeq(DateTime(2030, 1, 1)), 287); // 夹在 287，不循环
  });

  test('briefings.json: 3 issues, 7/11/11 items, full text stored locally',
      () async {
    final raw = await rootBundle.loadString('assets/data/briefings.json');
    final list = (jsonDecode(raw) as List)
        .map((e) => Briefing.fromJson(e as Map<String, dynamic>))
        .toList();
    expect(list.length, 3);
    expect(list.map((b) => b.date).toList(),
        ['2026-12-27', '2026-12-28', '2026-12-29']);
    expect(list[0].items.length, 7);
    expect(list[1].items.length, 11);
    expect(list[2].items.length, 11);
    expect(list[0].trendSummary.length, 3);
    expect(list[1].trendSummary.length, 3);
    expect(list[2].trendSummary.length, 4);
    for (final b in list) {
      for (final it in b.items) {
        expect(it.title, isNotEmpty);
        expect(it.body, isNotEmpty); // 正文存本地，不是只存链接
        expect(it.source, isNotEmpty);
        expect(it.url, startsWith('http'));
        expect(['storage', 'solar', 'wind'], contains(it.category));
      }
      final ids = b.items.map((i) => i.id).toSet();
      expect(ids.length, b.items.length);
    }
  });
}
