import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/app_database.dart';
import 'presentation/app_state.dart';
import 'presentation/l10n.dart';
import 'presentation/pages/briefing_page.dart';
import 'presentation/pages/home_page.dart';
import 'presentation/pages/words_page.dart';
import 'presentation/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  final appState = AppState(db);
  final settings = AppSettings();
  // 恢复保存的主题、字号与语言（读本地数据库；失败则用默认值，绝不阻塞启动）。
  try {
    final theme = await db.getSetting('theme');
    if (theme == 'light') settings.themeMode = AppThemeMode.light;
    if (theme == 'dark') settings.themeMode = AppThemeMode.dark;
    final scale = double.tryParse(await db.getSetting('font_scale') ?? '');
    if (scale != null) settings.fontScale = scale.clamp(0.9, 1.3);
    final lang = await db.getSetting('language');
    if (lang == 'zh') settings.language = AppLanguage.zh;
    if (lang == 'en') settings.language = AppLanguage.en;
  } catch (_) {}
  await appState.init();
  // 自动同步：仅在配置了同步 URL 且开关打开时才尝试；失败静默保留本地数据。
  if (await appState.sync.autoSync) {
    final url = await appState.sync.syncUrl;
    if (url != null && url.isNotEmpty) {
      await appState.runSyncFromUrl();
    }
  }
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider.value(value: settings),
      ],
      child: const NewsWorldApp(),
    ),
  );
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
    if (state.startupError != null) {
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
              Text(state.startupError!,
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
