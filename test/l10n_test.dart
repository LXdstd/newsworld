import 'package:flutter_test/flutter_test.dart';
import 'package:newsworld/domain/models.dart';
import 'package:newsworld/presentation/l10n.dart';
import 'package:newsworld/services/sync_service.dart';

/// 双语本地化测试：zh / en 两套文案 key 必须一一对应，
/// 缺 key 或参数替换失效时这里先失败，不让问题溜到界面上。
void main() {
  group('AppStrings key parity', () {
    test('zh / en 两套 key 集合完全一致', () {
      expect(AppStrings.en.keys.toSet(), AppStrings.zh.keys.toSet());
    });

    test('每条文案在两种语言下都不为空', () {
      for (final key in AppStrings.zh.keys) {
        expect(AppStrings.zh[key]!.trim(), isNotEmpty, reason: key);
        expect(AppStrings.en[key]!.trim(), isNotEmpty, reason: key);
      }
    });

    test('参数替换：占位符在两种语言下都被替换，不留 {…}', () {
      expect(
          AppStrings.translate('home.wordSeq', AppLanguage.zh, {'seq': 5}),
          '第 5 词');
      expect(
          AppStrings.translate('home.wordSeq', AppLanguage.en, {'seq': 5}),
          'Word 5');
      expect(
          AppStrings.translate('sync.done', AppLanguage.en,
              {'words': 1, 'news': 3}),
          contains('1 new word(s), 3 new article(s)'));
      expect(
          AppStrings.translate('sync.done', AppLanguage.zh,
              {'words': 1, 'news': 3}),
          contains('新增 1 个单词、3 条资讯'));
    });

    test('缺 key 时回退 key 本身（不应发生，仅作兜底）', () {
      expect(AppStrings.translate('no.such.key', AppLanguage.zh),
          'no.such.key');
    });
  });

  group('AppStrings.resolve', () {
    test('跟随系统：英文系统 → en，中文/其他语言 → zh', () {
      expect(AppStrings.resolve(AppLanguage.system, 'en'), AppLanguage.en);
      expect(AppStrings.resolve(AppLanguage.system, 'zh'), AppLanguage.zh);
      expect(AppStrings.resolve(AppLanguage.system, 'fr'), AppLanguage.zh);
      expect(AppStrings.resolve(AppLanguage.system, null), AppLanguage.zh);
    });

    test('显式选择优先于系统语言', () {
      expect(AppStrings.resolve(AppLanguage.zh, 'en'), AppLanguage.zh);
      expect(AppStrings.resolve(AppLanguage.en, 'zh'), AppLanguage.en);
    });
  });

  group('本地化 helpers', () {
    test('statusLabel：四种状态两种语言都有文案', () {
      for (final s in LearnStatus.values) {
        expect(statusLabel(AppLanguage.zh, s), isNotEmpty);
        expect(statusLabel(AppLanguage.en, s), isNotEmpty);
      }
      expect(statusLabel(AppLanguage.zh, LearnStatus.mastered), '已掌握');
      expect(statusLabel(AppLanguage.en, LearnStatus.mastered), 'Mastered');
    });

    test('formatFullDate：中文“年月日 · 星期X” / 英文“Weekday, Mon D, Y”', () {
      final d = DateTime(2026, 12, 29); // 星期二
      expect(formatFullDate(AppLanguage.zh, d), '2026年12月29日 · 星期二');
      expect(formatFullDate(AppLanguage.en, d), 'Tuesday, Dec 29, 2026');
    });

    test('greetingFor：按小时分段，两种语言都不为空', () {
      for (final h in [0, 7, 10, 13, 16, 21]) {
        expect(greetingFor(AppLanguage.zh, h), isNotEmpty);
        expect(greetingFor(AppLanguage.en, h), isNotEmpty);
      }
      expect(greetingFor(AppLanguage.zh, 8), '早上好');
      expect(greetingFor(AppLanguage.en, 8), 'Good morning');
    });

    test('formatSyncTime', () {
      final d = DateTime(2026, 12, 29, 7, 30);
      expect(formatSyncTime(AppLanguage.zh, d), '12月29日 07:30');
      expect(formatSyncTime(AppLanguage.en, d), 'Dec 29 07:30');
    });
  });

  group('SyncResult.messageFor', () {
    test('同步提示按语言取文案', () {
      const r = SyncResult(
          ok: false, messageKey: 'sync.notConfigured');
      expect(r.messageFor(AppLanguage.zh), contains('未配置同步地址'));
      expect(r.messageFor(AppLanguage.en), contains('No sync URL'));

      const done = SyncResult(
          ok: true,
          messageKey: 'sync.done',
          args: {'words': 1, 'news': 3});
      expect(done.messageFor(AppLanguage.zh), contains('新增 1 个单词'));
      expect(done.messageFor(AppLanguage.en), contains('1 new word(s)'));
    });
  });
}
