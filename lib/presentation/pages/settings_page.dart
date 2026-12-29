import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../version.dart';
import '../app_state.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 设置页：语言、主题、字号、自动同步、同步配置、离线内容管理、
/// 发音设置、数据备份与恢复、关于。
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late TextEditingController _urlCtrl;
  bool _autoSync = false;
  String? _syncUrl;
  String? _lastSync;
  int _wordCount = 0;
  int _newsCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController();
    _load();
  }

  Future<void> _load() async {
    // 本地数据读失败（例如数据库一时打不开）也不让设置页崩掉：
    // 读到多少用多少，读不到的用默认值，页面照常显示。
    try {
      final state = context.read<AppState>();
      _syncUrl = await state.sync.syncUrl;
      _lastSync = await state.sync.lastSyncAt;
      _autoSync = await state.sync.autoSync;
      _wordCount = await state.db.countWords();
      _newsCount = await state.db.countNews();
      _urlCtrl.text = _syncUrl ?? '';
    } catch (_) {
      // 保持默认值（_syncUrl 为 null、计数为 0），页面继续渲染。
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  String _fontName(AppSettings settings) {
    final s = settings.fontScale;
    if (s == 0.9) return settings.tr('settings.fontSmall');
    if (s == 1.0) return settings.tr('settings.fontStandard');
    if (s == 1.15) return settings.tr('settings.fontLarge');
    return settings.tr('settings.fontXLarge');
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(settings.tr('settings.title'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              children: [
                SectionTitle(settings.tr('settings.language')),
                Card(
                  child: RadioGroup<AppLanguage>(
                    groupValue: settings.language,
                    onChanged: (v) {
                      if (v != null) {
                        settings.setLanguage(v);
                        state.db.setSetting('language', v.name);
                      }
                    },
                    child: Column(
                      children: [
                        for (final l in AppLanguage.values)
                          RadioListTile<AppLanguage>(
                            title: Text(switch (l) {
                              AppLanguage.system =>
                                settings.tr('settings.langSystem'),
                              AppLanguage.zh =>
                                settings.tr('settings.langZh'),
                              AppLanguage.en =>
                                settings.tr('settings.langEn'),
                            }),
                            value: l,
                            activeColor: AppColors.accent,
                          ),
                        Padding(
                          padding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          child: Text(
                            settings.tr('settings.langNote'),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SectionTitle(settings.tr('settings.appearance')),
                Card(
                  child: RadioGroup<AppThemeMode>(
                    groupValue: settings.themeMode,
                    onChanged: (v) {
                      if (v != null) {
                        settings.setTheme(v);
                        state.db.setSetting('theme', v.name);
                      }
                    },
                    child: Column(
                      children: [
                        for (final m in AppThemeMode.values)
                          RadioListTile<AppThemeMode>(
                            title: Text(switch (m) {
                              AppThemeMode.system =>
                                settings.tr('settings.themeSystem'),
                              AppThemeMode.light =>
                                settings.tr('settings.themeLight'),
                              AppThemeMode.dark =>
                                settings.tr('settings.themeDark'),
                            }),
                            value: m,
                            activeColor: AppColors.accent,
                          ),
                      ],
                    ),
                  ),
                ),
                SectionTitle(settings.tr('settings.fontSize')),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            settings.tr('settings.fontCurrent',
                                {'name': _fontName(settings)}),
                            style: Theme.of(context).textTheme.bodyLarge),
                        Slider(
                          value: settings.fontScale,
                          min: 0.9,
                          max: 1.3,
                          divisions: 3,
                          activeColor: AppColors.accent,
                          label: settings.fontScale.toStringAsFixed(2),
                          onChanged: (v) {
                            settings.setFontScale(v);
                            state.db.setSetting(
                                'font_scale', v.toString());
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                SectionTitle(settings.tr('settings.sync')),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _urlCtrl,
                          // 关闭拼写检查：部分 Android 机型上系统拼写检查服务
                          // 会在输入框构建时抛空值错误（界面渲染失败）。
                          spellCheckConfiguration:
                              const SpellCheckConfiguration.disabled(),
                          decoration: InputDecoration(
                            labelText: settings.tr('settings.syncUrlLabel'),
                            hintText: settings.tr('settings.syncUrlHint'),
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          settings.tr('settings.syncNote'),
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.accent),
                              onPressed: () async {
                                await state.sync
                                    .setSyncUrl(_urlCtrl.text);
                                await _load();
                                if (context.mounted) {
                                  showSnack(context,
                                      settings.tr('settings.urlSaved'));
                                }
                              },
                              child: Text(settings.tr('settings.saveUrl')),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () async {
                                final r = await state.runSyncFromUrl();
                                if (context.mounted) {
                                  showSnack(
                                      context,
                                      r.messageFor(
                                          settings.effectiveLanguage));
                                }
                                await _load();
                              },
                              child: Text(settings.tr('settings.syncNow')),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () async {
                                final r = await state.runSyncFromFile();
                                if (context.mounted) {
                                  showSnack(
                                      context,
                                      r.messageFor(
                                          settings.effectiveLanguage));
                                }
                                await _load();
                              },
                              child: Text(settings.tr('settings.importFile')),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          title: Text(settings.tr('settings.autoSync')),
                          subtitle: Text(_syncUrl == null || _syncUrl!.isEmpty
                              ? settings.tr('settings.autoSyncOff')
                              : settings.tr('settings.autoSyncOn')),
                          value: _autoSync,
                          activeThumbColor: AppColors.accent,
                          onChanged:
                              (_syncUrl == null || _syncUrl!.isEmpty)
                                  ? null
                                  : (v) async {
                                      await state.sync.setAutoSync(v);
                                      setState(() => _autoSync = v);
                                    },
                        ),
                        Text(
                          settings.tr('settings.lastSync', {
                            't': _lastSync ??
                                settings.tr('settings.lastSyncNever'),
                          }),
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6)),
                        ),
                      ],
                    ),
                  ),
                ),
                SectionTitle(settings.tr('settings.offlineContent')),
                Card(
                  child: ListTile(
                    title: Text(settings.tr('settings.savedContent')),
                    subtitle: Text(settings.tr('settings.savedCounts',
                        {'w': _wordCount, 'n': _newsCount})),
                    trailing: Text(
                        state.online
                            ? settings.tr('settings.online')
                            : settings.tr('settings.offline'),
                        style: const TextStyle(color: AppColors.accent)),
                  ),
                ),
                SectionTitle(settings.tr('settings.pronunciation')),
                Card(
                  child: SwitchListTile(
                    title: Text(settings.tr('settings.ttsTitle')),
                    subtitle: Text(settings.tr('settings.ttsSubtitle')),
                    value: settings.ttsEnabled,
                    activeThumbColor: AppColors.accent,
                    onChanged: (v) => settings.setTtsEnabled(v),
                  ),
                ),
                SectionTitle(settings.tr('settings.backup')),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                                backgroundColor: AppColors.accent),
                            onPressed: () => _exportBackup(context, state),
                            child:
                                Text(settings.tr('settings.exportBackup')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _importBackup(context, state),
                            child:
                                Text(settings.tr('settings.importBackup')),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SectionTitle(settings.tr('settings.about')),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('NewsWorld $kAppVersion',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(settings.tr('settings.aboutBody')),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _exportBackup(BuildContext context, AppState state) async {
    final settings = context.read<AppSettings>();
    try {
      final data = await state.db.exportBackup();
      final dir = await getApplicationDocumentsDirectory();
      final file = File(
          '${dir.path}/newsworld-backup-${DateTime.now().toIso8601String().substring(0, 10)}.json');
      await file.writeAsString(jsonEncode(data));
      if (context.mounted) {
        showSnack(
            context,
            settings.tr('settings.backupExported',
                {'path': file.path}));
      }
    } catch (e) {
      if (context.mounted) {
        showSnack(context,
            settings.tr('settings.backupExportFailed', {'error': e}));
      }
    }
  }

  Future<void> _importBackup(BuildContext context, AppState state) async {
    final settings = context.read<AppSettings>();
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = picked?.files.single.path;
    if (path == null) return;
    try {
      final text = await File(path).readAsString();
      final data = jsonDecode(text) as Map<String, dynamic>;
      await state.db.importBackup(data);
      await state.refreshAll();
      if (context.mounted) {
        showSnack(context, settings.tr('settings.backupRestored'));
      }
    } on FormatException catch (e) {
      // importBackup 用哨兵 'INVALID_BACKUP' 表示格式校验失败，显示本地化文案。
      if (context.mounted) {
        showSnack(
            context,
            e.message == 'INVALID_BACKUP'
                ? settings.tr('settings.backupInvalid')
                : settings.tr('settings.backupRestoreFailed',
                    {'error': e}));
      }
    } catch (e) {
      if (context.mounted) {
        showSnack(context,
            settings.tr('settings.backupRestoreFailed', {'error': e}));
      }
    }
  }
}
