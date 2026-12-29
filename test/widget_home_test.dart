import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:newsworld/data/app_database.dart';
import 'package:newsworld/domain/models.dart';
import 'package:newsworld/main.dart';
import 'package:newsworld/presentation/app_state.dart';
import 'package:newsworld/presentation/l10n.dart';
import 'package:newsworld/presentation/pages/settings_page.dart';
import 'package:newsworld/presentation/theme.dart';
import 'package:provider/provider.dart';

/// 用真实种子数据复现真机上的渲染崩溃：
/// 首页（今日单词卡 + 今日早报卡 + 进度卡）与设置页（同步地址输入框）
/// 在真机上抛 "Null check operator used on a null value"。
/// AppState 直接用 JSON 里的对象填充，不走数据库，排除 DB 差异。
Future<AppState> loadRealState() async {
  final state = AppState(AppDatabase());
  final words = <WordEntry>[];
  for (var i = 1; i <= 3; i++) {
    final raw = await rootBundle.loadString('assets/data/words-$i.json');
    final list = jsonDecode(raw) as List;
    words.addAll(
        list.map((e) => WordEntry.fromJson(e as Map<String, dynamic>)));
  }
  final rawB = await rootBundle.loadString('assets/data/briefings.json');
  final briefings = (jsonDecode(rawB) as List).map((b) {
    final m = b as Map<String, dynamic>;
    return Briefing(
      id: m['date'] as String,
      date: m['date'] as String,
      theme: m['theme'] as String,
      trendSummary: (m['trend'] as List).cast<String>(),
      items: (m['items'] as List)
          .map((e) => NewsItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }).toList()
    ..sort((a, b) => b.date.compareTo(a.date));
  state.words = words;
  state.briefings = briefings;
  state.ready = true;
  state.online = true;
  return state;
}

Widget wrap(AppState state, AppSettings settings, Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppState>.value(value: state),
      ChangeNotifierProvider<AppSettings>.value(value: settings),
    ],
    child: MaterialApp(
      theme: AppSettings.lightTheme(settings.fontScale),
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('首页：真实数据 + 中文，不抛渲染异常', (tester) async {
    final state = await loadRealState();
    final settings = AppSettings()..language = AppLanguage.zh;
    await tester.pumpWidget(wrap(state, settings, const MainShell()));
    await tester.pump();
    expect(tester.takeException(), isNull);
    // 今日单词与今日早报都应出现
    expect(find.text('reluctant'), findsOneWidget);
    expect(find.textContaining('政策与标准双线收紧'), findsOneWidget);
    expect(find.textContaining('界面渲染失败'), findsNothing);
  });

  testWidgets('首页：真实数据 + 英文，不抛渲染异常', (tester) async {
    final state = await loadRealState();
    final settings = AppSettings()..language = AppLanguage.en;
    await tester.pumpWidget(wrap(state, settings, const MainShell()));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('界面渲染失败'), findsNothing);
  });

  testWidgets('设置页：真实数据 + 中文，同步输入框不抛异常', (tester) async {
    final state = await loadRealState();
    final settings = AppSettings()..language = AppLanguage.zh;
    await tester.pumpWidget(wrap(state, settings, const SettingsPage()));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.textContaining('界面渲染失败'), findsNothing);
  });
}
