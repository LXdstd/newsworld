// 中英双语本地化：手写轻量实现，不引入 flutter_localizations 等重依赖。
//
// 只覆盖 App 界面文案。单词内容本身就是中英对照的学习内容、
// 早报新闻是中文资讯原文，都保持原样、不做机器翻译（见 README「双语说明」）。
// 纯 Dart，不依赖 Flutter，便于单元测试（key 一一对应由测试保证）。
library;

import 'package:newsworld/domain/models.dart';

/// 语言偏好：system 跟随系统 / zh 中文 / en English。
/// 存到 sqflite settings 表的 `language` 键，值为 name（system/zh/en）。
enum AppLanguage { system, zh, en }

/// 界面文案：zh / en 两套 map，key 必须一一对应
/// （test/l10n_test.dart 会断言两套 key 集合完全相等）。
class AppStrings {
  static const Map<String, String> zh = {
    'nav.home': '首页',
    'nav.words': '单词',
    'nav.briefing': '早报',
    'settings.tooltip': '设置',
    'home.todayWord': '今日单词',
    'home.recentWords': '最近单词',
    'home.todayBriefing': '今日早报',
    'home.allBriefings': '全部早报',
    'home.progress': '学习进度',
    'home.loadingWords': '词库加载中…',
    'home.noBriefing': '暂无已保存的早报，联网后同步获取。',
    'home.wordSeq': '第 {seq} 词',
    'home.startLearning': '开始学习',
    'home.ttsLabel': '系统合成发音',
    'home.ttsUnavailable': '系统发音暂不可用，请检查系统语音设置。',
    'home.itemsCount': '共 {n} 条资讯，点击阅读全文',
    'home.progressToday': '今日学习',
    'home.progressMastered': '累计掌握',
    'home.progressDue': '待复习',
    'home.countWords': '{n} 词',
    'home.greeting': '{g}，RiceRain',
    'sync.online': '已联网 · {last}',
    'sync.offline': '离线 · 本地内容可用 · {last}',
    'sync.lastNever': '尚未同步过',
    'sync.lastAt': '最后同步 {time}',
    'sync.sync': '同步',
    'sync.notConfigured': '未配置同步地址，请在同步设置中填写，或使用文件导入。',
    'sync.httpError': '同步失败：服务器返回 {code}，已保留旧数据。',
    'sync.networkUnavailable': '网络不可用，已保留旧数据。',
    'sync.formatError': '同步文件格式错误：{error}，已保留旧数据。',
    'sync.failed': '同步失败：{error}，已保留旧数据。',
    'sync.noFile': '未选择文件。',
    'sync.fileFormatError': '文件格式错误：{error}，已保留旧数据。',
    'sync.fileFailed': '导入失败：{error}，已保留旧数据。',
    'sync.done': '同步完成：新增 {words} 个单词、{news} 条资讯（重复内容已跳过，学习进度与收藏未动）。',
    'words.title': '单词',
    'words.reviewTooltip': '复习（{n} 待复习）',
    'words.shuffleTooltip': '随机抽卡',
    'words.searchHint': '搜索单词或中文释义',
    'words.sortSeq': '按顺序',
    'words.sortAlpha': '按字母',
    'words.filterAll': '全部',
    'words.filterFresh': '新词',
    'words.filterLearning': '学习中',
    'words.filterReview': '待复习',
    'words.filterMastered': '已掌握',
    'words.filterFav': '收藏',
    'words.empty': '没有符合条件的单词',
    'words.learnToday': '学习今日单词',
    'words.fav': '收藏',
    'words.unfav': '取消收藏',
    'words.known': '认识',
    'words.enterLearn': '进入学习模式',
    'words.markedKnown': '已标记认识，下次复习已安排。',
    'words.detailHeader': '第 {seq} 词 · {status}',
    'words.studyOf': '学习 · 第 {seq} / 287 词',
    'words.showMeaning': '显示释义',
    'words.prev': '上一个',
    'words.next': '下一个',
    'words.unknown': '不认识',
    'words.knownSnack': '认识 ✓ 已记录，下次复习已安排',
    'words.unknownSnack': '不认识 · 明天再复习这个词',
    'words.reviewTitle': '复习',
    'words.reviewOf': '复习 · {i} / {n}',
    'words.reviewEmpty': '当前没有待复习的单词。\n学习过的词会在 1 / 3 / 7 / 15 / 30 天后回来复习。',
    'words.thinkFirst': '先想一想这个词的意思，再点“显示释义”。',
    'detail.meaningZh': '中文释义',
    'detail.meaningEn': '英文释义',
    'detail.examples': '例句',
    'detail.synonyms': '同义词',
    'detail.antonyms': '反义词',
    'detail.memoryTip': '记忆提示',
    'detail.ttsNote': '发音为系统合成发音（Android TTS），非真人录音。',
    'detail.ttsTooltip': '系统合成发音',
    'detail.phoneticLine': '英 {uk} · 美 {us}',
    'briefing.title': '每日早报',
    'briefing.syncTooltip': '同步最新早报',
    'briefing.offlineSnack': '当前离线，显示已保存的早报。',
    'briefing.empty': '暂无已保存的早报，联网后同步获取。',
    'briefing.filterAll': '全部',
    'briefing.catStorage': '储能',
    'briefing.catSolar': '光伏',
    'briefing.catWind': '风电',
    'briefing.filterFav': '收藏',
    'briefing.itemsCount': '共 {n} 条',
    'briefing.detailTitle': '{date} 早报',
    'briefing.subtitle': '{date} · {weekday} · 新能源行业早报',
    'briefing.deleteItem': '删除整期',
    'briefing.deleteTitle': '删除整期早报？',
    'briefing.deleteBody': '将删除 {date} 的全部 {n} 条资讯，可通过同步重新获取。',
    'briefing.cancel': '取消',
    'briefing.delete': '删除',
    'briefing.trend': '当日趋势小结',
    'briefing.source': '来源：{s}',
    'briefing.published': '发布时间：{t}',
    'briefing.originalLink': '原文链接',
    'briefing.deleteOne': '删除这条',
    'briefing.deletedOne': '已删除这条资讯。',
    'briefing.fav': '收藏',
    'briefing.unfav': '取消收藏',
    'settings.title': '设置',
    'settings.appearance': '外观',
    'settings.themeSystem': '跟随系统',
    'settings.themeLight': '浅色模式',
    'settings.themeDark': '深色模式',
    'settings.fontSize': '阅读字号',
    'settings.fontCurrent': '当前字号：{name}',
    'settings.fontSmall': '小',
    'settings.fontStandard': '标准',
    'settings.fontLarge': '大',
    'settings.fontXLarge': '特大',
    'settings.language': '语言',
    'settings.langSystem': '跟随系统',
    'settings.langZh': '中文',
    'settings.langEn': 'English',
    'settings.langNote': '界面语言立即生效；单词内容与早报正文保持原样，不做翻译。',
    'settings.sync': '同步',
    'settings.syncUrlLabel': '同步地址（updates.json 的 URL）',
    'settings.syncUrlHint': '留空则只用文件导入',
    'settings.syncNote':
        '默认使用本仓库的 GitHub raw 地址，由 RR 每天更新（07:09 单词、07:30 早报）。也可改成你自己的公开地址；留空则只用文件导入，不联网同步。',
    'settings.saveUrl': '保存地址',
    'settings.syncNow': '立即同步',
    'settings.importFile': '文件导入',
    'settings.autoSync': '联网后自动同步',
    'settings.autoSyncOff': '未配置同步地址时此开关无效',
    'settings.autoSyncOn': '打开后每次启动并联网时自动拉取更新',
    'settings.lastSync': '最后成功同步：{t}',
    'settings.lastSyncNever': '尚未同步过',
    'settings.offlineContent': '离线内容',
    'settings.savedContent': '已保存内容',
    'settings.savedCounts': '单词 {w} 个 · 早报资讯 {n} 条',
    'settings.online': '已联网',
    'settings.offline': '离线',
    'settings.pronunciation': '发音',
    'settings.ttsTitle': '单词发音（系统合成发音）',
    'settings.ttsSubtitle': '使用 Android 系统 TTS，非真人录音',
    'settings.backup': '数据备份与恢复',
    'settings.exportBackup': '导出备份',
    'settings.importBackup': '导入恢复',
    'settings.about': '关于',
    'settings.aboutBody':
        '离线优先的 CET-6 单词学习与新能源行业早报 App。词库 287 词按 RiceRain 的推送顺序排列；早报只含储能、光伏、风电三个板块，内容来自已核验的公开报道，全文保存在本地，离线可读。同步地址未配置时，App 不联网同步，可通过文件导入 updates.json 获取新内容。',
    'settings.urlSaved': '同步地址已保存。',
    'settings.backupExported': '备份已导出到：{path}',
    'settings.backupExportFailed': '导出失败：{error}',
    'settings.backupRestored': '恢复成功，数据已替换为备份内容。',
    'settings.backupRestoreFailed': '恢复失败（原数据未动）：{error}',
    'settings.backupInvalid': '不是有效的 NewsWorld 备份文件。',
    'status.fresh': '新词',
    'status.learning': '学习中',
    'status.review': '待复习',
    'status.mastered': '已掌握',
    'app.name': 'NewsWorld',
    'startup.failed': '启动失败',
    'startup.retry': '重试',
  };

  static const Map<String, String> en = {
    'nav.home': 'Home',
    'nav.words': 'Words',
    'nav.briefing': 'Briefing',
    'settings.tooltip': 'Settings',
    'home.todayWord': "Today's Word",
    'home.recentWords': 'Recent Words',
    'home.todayBriefing': "Today's Briefing",
    'home.allBriefings': 'All Briefings',
    'home.progress': 'Learning Progress',
    'home.loadingWords': 'Loading vocabulary…',
    'home.noBriefing': 'No saved briefing yet. Connect to sync and fetch the latest.',
    'home.wordSeq': 'Word {seq}',
    'home.startLearning': 'Start Learning',
    'home.ttsLabel': 'System TTS voice',
    'home.ttsUnavailable': 'System voice unavailable. Check your system speech settings.',
    'home.itemsCount': '{n} articles — tap to read',
    'home.progressToday': 'Today',
    'home.progressMastered': 'Mastered',
    'home.progressDue': 'Due for review',
    'home.countWords': '{n} words',
    'home.greeting': '{g}, RiceRain',
    'sync.online': 'Online · {last}',
    'sync.offline': 'Offline · saved content available · {last}',
    'sync.lastNever': 'Never synced',
    'sync.lastAt': 'Last synced {time}',
    'sync.sync': 'Sync',
    'sync.notConfigured': 'No sync URL configured. Add one in Sync settings or import a file.',
    'sync.httpError': 'Sync failed: server returned {code}. Your data was kept.',
    'sync.networkUnavailable': 'Network unavailable. Your data was kept.',
    'sync.formatError': 'Sync file format error: {error}. Your data was kept.',
    'sync.failed': 'Sync failed: {error}. Your data was kept.',
    'sync.noFile': 'No file selected.',
    'sync.fileFormatError': 'File format error: {error}. Your data was kept.',
    'sync.fileFailed': 'Import failed: {error}. Your data was kept.',
    'sync.done': 'Sync done: {words} new word(s), {news} new article(s). Duplicates skipped; progress and favorites untouched.',
    'words.title': 'Words',
    'words.reviewTooltip': 'Review ({n} due)',
    'words.shuffleTooltip': 'Random card',
    'words.searchHint': 'Search words or Chinese meanings',
    'words.sortSeq': 'In order',
    'words.sortAlpha': 'A–Z',
    'words.filterAll': 'All',
    'words.filterFresh': 'New',
    'words.filterLearning': 'Learning',
    'words.filterReview': 'For review',
    'words.filterMastered': 'Mastered',
    'words.filterFav': 'Favorites',
    'words.empty': 'No words match',
    'words.learnToday': "Learn today's word",
    'words.fav': 'Favorite',
    'words.unfav': 'Unfavorite',
    'words.known': 'I know it',
    'words.enterLearn': 'Study mode',
    'words.markedKnown': 'Marked as known. Next review scheduled.',
    'words.detailHeader': 'Word {seq} · {status}',
    'words.studyOf': 'Study · Word {seq} of 287',
    'words.showMeaning': 'Show meaning',
    'words.prev': 'Previous',
    'words.next': 'Next',
    'words.unknown': "I don't know it",
    'words.knownSnack': 'Known ✓ saved, next review scheduled',
    'words.unknownSnack': "Not yet — we'll review it again tomorrow",
    'words.reviewTitle': 'Review',
    'words.reviewOf': 'Review · {i} of {n}',
    'words.reviewEmpty': 'No words due for review right now.\nWords you’ve studied come back after 1 / 3 / 7 / 15 / 30 days.',
    'words.thinkFirst': 'Think about what this word means first, then tap “Show meaning”.',
    'detail.meaningZh': 'Chinese meaning',
    'detail.meaningEn': 'English definition',
    'detail.examples': 'Examples',
    'detail.synonyms': 'Synonyms',
    'detail.antonyms': 'Antonyms',
    'detail.memoryTip': 'Memory tip',
    'detail.ttsNote': 'Pronunciation is system-synthesized speech (Android TTS), not a human recording.',
    'detail.ttsTooltip': 'System-synthesized voice',
    'detail.phoneticLine': 'UK {uk} · US {us}',
    'briefing.title': 'Daily Briefing',
    'briefing.syncTooltip': 'Sync latest briefing',
    'briefing.offlineSnack': 'You’re offline — showing saved briefings.',
    'briefing.empty': 'No saved briefings yet. Connect to sync and fetch the latest.',
    'briefing.filterAll': 'All',
    'briefing.catStorage': 'Energy Storage',
    'briefing.catSolar': 'Solar PV',
    'briefing.catWind': 'Wind Power',
    'briefing.filterFav': 'Favorites',
    'briefing.itemsCount': '{n} articles',
    'briefing.detailTitle': '{date} Briefing',
    'briefing.subtitle': '{date} · {weekday} · New Energy Briefing',
    'briefing.deleteItem': 'Delete issue',
    'briefing.deleteTitle': 'Delete this whole briefing?',
    'briefing.deleteBody': 'This deletes all {n} articles from {date}. You can get them back by syncing.',
    'briefing.cancel': 'Cancel',
    'briefing.delete': 'Delete',
    'briefing.trend': "Today's takeaways",
    'briefing.source': 'Source: {s}',
    'briefing.published': 'Published: {t}',
    'briefing.originalLink': 'Original article',
    'briefing.deleteOne': 'Delete this article',
    'briefing.deletedOne': 'Article deleted.',
    'briefing.fav': 'Favorite',
    'briefing.unfav': 'Unfavorite',
    'settings.title': 'Settings',
    'settings.appearance': 'Appearance',
    'settings.themeSystem': 'Follow system',
    'settings.themeLight': 'Light',
    'settings.themeDark': 'Dark',
    'settings.fontSize': 'Reading font size',
    'settings.fontCurrent': 'Current size: {name}',
    'settings.fontSmall': 'Small',
    'settings.fontStandard': 'Standard',
    'settings.fontLarge': 'Large',
    'settings.fontXLarge': 'Extra large',
    'settings.language': 'Language',
    'settings.langSystem': 'Follow system',
    'settings.langZh': '中文',
    'settings.langEn': 'English',
    'settings.langNote': 'Applies immediately. Word entries and briefing articles stay as they are — they are not translated.',
    'settings.sync': 'Sync',
    'settings.syncUrlLabel': 'Sync URL (address of updates.json)',
    'settings.syncUrlHint': 'Leave empty to use file import only',
    'settings.syncNote':
        'Defaults to this repo’s GitHub raw URL, updated daily by RR (words at 07:09, briefing at 07:30). You can change it to your own public address; leave it empty to use file import only, with no online sync.',
    'settings.saveUrl': 'Save URL',
    'settings.syncNow': 'Sync now',
    'settings.importFile': 'Import file',
    'settings.autoSync': 'Auto-sync when online',
    'settings.autoSyncOff': 'Needs a sync URL to work',
    'settings.autoSyncOn': 'When on, pulls updates on launch while online',
    'settings.lastSync': 'Last successful sync: {t}',
    'settings.lastSyncNever': 'Never synced',
    'settings.offlineContent': 'Offline content',
    'settings.savedContent': 'Saved content',
    'settings.savedCounts': '{w} words · {n} articles',
    'settings.online': 'Online',
    'settings.offline': 'Offline',
    'settings.pronunciation': 'Pronunciation',
    'settings.ttsTitle': 'Word pronunciation (system-synthesized voice)',
    'settings.ttsSubtitle': 'Uses Android system TTS, not a human recording',
    'settings.backup': 'Backup & restore',
    'settings.exportBackup': 'Export backup',
    'settings.importBackup': 'Restore from backup',
    'settings.about': 'About',
    'settings.aboutBody':
        'Offline-first CET-6 vocabulary and new-energy briefing app. 287 words in RiceRain’s push order; briefings cover storage, solar PV and wind only, from verified public sources, stored in full on-device for offline reading. Without a sync URL the app never syncs online — import updates.json from a file instead.',
    'settings.urlSaved': 'Sync URL saved.',
    'settings.backupExported': 'Backup exported to: {path}',
    'settings.backupExportFailed': 'Export failed: {error}',
    'settings.backupRestored': 'Restore complete — data replaced with the backup.',
    'settings.backupRestoreFailed': 'Restore failed (your data was not changed): {error}',
    'settings.backupInvalid': 'Not a valid NewsWorld backup file.',
    'status.fresh': 'New',
    'status.learning': 'Learning',
    'status.review': 'For review',
    'status.mastered': 'Mastered',
    'app.name': 'NewsWorld',
    'startup.failed': 'Startup failed',
    'startup.retry': 'Retry',
  };

  /// 取文案：缺 key 时回退中文、再回退 key 本身（不应发生，测试会拦住）。
  static String translate(String key, AppLanguage lang,
      [Map<String, Object>? params]) {
    final map = lang == AppLanguage.en ? en : zh;
    var s = map[key] ?? zh[key] ?? key;
    params?.forEach((k, v) => s = s.replaceAll('{$k}', v.toString()));
    return s;
  }

  /// 偏好 system 时按系统语言解析：英文 → en，其余（中文及所有其他语言）→ zh。
  static AppLanguage resolve(AppLanguage pref, String? systemLanguageCode) {
    if (pref != AppLanguage.system) return pref;
    return systemLanguageCode?.toLowerCase() == 'en'
        ? AppLanguage.en
        : AppLanguage.zh;
  }
}

/// 学习状态的本地化标签（替代原来只写中文的 statusZh）。
String statusLabel(AppLanguage lang, LearnStatus s) => switch (s) {
      LearnStatus.fresh => AppStrings.translate('status.fresh', lang),
      LearnStatus.learning => AppStrings.translate('status.learning', lang),
      LearnStatus.review => AppStrings.translate('status.review', lang),
      LearnStatus.mastered => AppStrings.translate('status.mastered', lang),
    };

const _weekdaysZh = ['星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日'];
const _weekdaysEn = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday'
];
const _monthsEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec'
];

String weekdayName(AppLanguage lang, int weekday) =>
    (lang == AppLanguage.en ? _weekdaysEn : _weekdaysZh)[weekday - 1];

/// 问候语：按小时分段（与原来 greetingZh 的分段一致，只换语言）。
String greetingFor(AppLanguage lang, int hour) {
  if (lang == AppLanguage.en) {
    if (hour < 6) return 'Burning the midnight oil';
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }
  if (hour < 6) return '夜深了';
  if (hour < 9) return '早上好';
  if (hour < 12) return '上午好';
  if (hour < 14) return '中午好';
  if (hour < 18) return '下午好';
  return '晚上好';
}

/// 完整日期：中文“2026年12月29日 · 星期二” / 英文“Tuesday, Dec 29, 2026”。
String formatFullDate(AppLanguage lang, DateTime d) {
  final w = weekdayName(lang, d.weekday);
  if (lang == AppLanguage.en) {
    return '$w, ${_monthsEn[d.month - 1]} ${d.day}, ${d.year}';
  }
  return '${d.year}年${d.month}月${d.day}日 · $w';
}

/// 日期 + 星期：中文“2026-12-29 · 星期二” / 英文“2026-12-29 · Tuesday”。
String formatDateWithWeekday(AppLanguage lang, DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} · ${weekdayName(lang, d.weekday)}';

/// 同步时间：中文“12月29日 07:30” / 英文“Dec 29 07:30”。
String formatSyncTime(AppLanguage lang, DateTime d) {
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  if (lang == AppLanguage.en) {
    return '${_monthsEn[d.month - 1]} ${d.day} $hh:$mm';
  }
  return '${d.month}月${d.day}日 $hh:$mm';
}
