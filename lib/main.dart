import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/app_database.dart';
import 'presentation/app_state.dart';
import 'presentation/l10n.dart';
import 'presentation/pages/briefing_page.dart';
import 'presentation/pages/home_page.dart';
import 'presentation/pages/words_page.dart';
import 'presentation/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Release 下构建错误也不再静默：显示异常 + 出错的 widget + 完整堆栈前 20 行
  // （不过滤 package，框架 / 插件层抛出的空值错误也能定位）。
  ErrorWidget.builder = (details) {
    final stackLines = details.stack
        ?.toString()
        .split('\n')
        .take(20)
        .join('\n');
    return Material(
      color: const Color(0xFFF7F6F2),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('界面渲染失败：',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20)),
              const SizedBox(height: 8),
              Text('${details.exception}', textAlign: TextAlign.center),
              if (details.context != null) ...[
                const SizedBox(height: 8),
                Text('出错位置：${details.context}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12)),
              ],
              if (stackLines != null && stackLines.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(stackLines,
                    style: const TextStyle(fontSize: 12, height: 1.5)),
              ],
            ],
          ),
        ),
      ),
    );
  };
  final db = AppDatabase();
  final appState = AppState(db);
  final settings = AppSettings();
  // 先出界面（加载态），再后台初始化：任何一步卡住或失败，
  // 界面上都有转圈或错误页，不会再停在原生启动背景上。
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider.value(value: settings),
      ],
      child: const NewsWorldApp(),
    ),
  );
  // ignore: unawaited_futures
  _startAsync(appState, settings);
}

/// 首帧之后的后台启动：建库、恢复设置、同步。任何异常都落在
/// AppState.startupError（错误页显示），绝不抛到 main() 外。
Future<void> _startAsync(AppState appState, AppSettings settings) async {
  try {
    await appState.init().timeout(const Duration(seconds: 20),
        onTimeout: () {
      appState.markStartupFailed('启动超时（20 秒），请点重试，或卸载重装。');
    });
  } catch (_) {
    // init 内部已处理数据库失败；这里只防漏网异常。
  }
  if (appState.startupError != null) return;
  // 恢复保存的主题、字号与语言（读本地数据库；失败则用默认值）。
  try {
    final theme = await appState.db.getSetting('theme');
    if (theme == 'light') settings.themeMode = AppThemeMode.light;
    if (theme == 'dark') settings.themeMode = AppThemeMode.dark;
    final scale =
        double.tryParse(await appState.db.getSetting('font_scale') ?? '');
    if (scale != null) settings.fontScale = scale.clamp(0.9, 1.3);
    final lang = await appState.db.getSetting('language');
    if (lang == 'zh') settings.language = AppLanguage.zh;
    if (lang == 'en') settings.language = AppLanguage.en;
  } catch (_) {}
  // 自动同步：仅在配置了同步 URL 且开关打开时才尝试；失败静默保留本地数据。
  try {
    if (await appState.sync.autoSync) {
      final url = await appState.sync.syncUrl;
      if (url != null && url.isNotEmpty) {
        await appState.runSyncFromUrl();
      }
    }
  } catch (_) {}
}

class NewsWorldApp extends StatelessWidget {
  const NewsWorldApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    return MaterialApp(
      title: 'NewsWorld',
      debugShowCheckedModeBanner: false,
      theme: AppSettings.lightTheme(settings.fontScale),
      darkTheme: AppSettings.darkTheme(settings.fontScale),
      themeMode: settings.flutterThemeMode,
      // 语言：显式选择 zh/en 时指定 locale；跟随系统时为 null，
      // 由 AppSettings.effectiveLanguage 按系统语言解析（英文→en，其余→zh）。
      // 未引入 flutter_localizations：全部界面文案由 lib/presentation/l10n.dart
      // 手写提供，框架自带的少量文案（如返回按钮）保持英文默认值即可。
      locale: settings.language == AppLanguage.system
          ? null
          : Locale(settings.language.name),
      supportedLocales: const [Locale('zh'), Locale('en')],
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _pages = [
    HomePage(),
    WordsPage(),
    BriefingListPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = context.watch<AppSettings>();
    if (!state.ready) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final startupError = state.startupError;
    if (startupError != null) {
      return Scaffold(
        appBar: AppBar(title: Text(settings.tr('app.name'))),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 16),
              Text(settings.tr('startup.failed'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text(startupError,
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => state.retryInit(),
                child: Text(settings.tr('startup.retry')),
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: [
          BottomNavigationBarItem(
              icon: const Icon(Icons.home_outlined),
              activeIcon: const Icon(Icons.home),
              label: settings.tr('nav.home')),
          BottomNavigationBarItem(
              icon: const Icon(Icons.book_outlined),
              activeIcon: const Icon(Icons.book),
              label: settings.tr('nav.words')),
          BottomNavigationBarItem(
              icon: const Icon(Icons.newspaper_outlined),
              activeIcon: const Icon(Icons.newspaper),
              label: settings.tr('nav.briefing')),
        ],
      ),
    );
  }
}
