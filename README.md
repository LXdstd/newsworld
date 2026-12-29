# NewsWorld

离线优先的 CET-6 单词学习与新能源行业早报 App（Android），
为 RiceRain 个人使用。把原来 Muse 里的两个空间——
「每日六级单词推送」与「新能源行业早报」——合进一个独立 App。

## 功能

- **首页**：日期/星期/问候、今日单词（按推送日历：2026-12-29 为第 110 词
  reluctant，之后每天 +1）、今日早报摘要、学习进度（今日学习数 / 累计掌握 /
  待复习数）、网络状态与最后同步时间。离线照常显示本地内容，不弹窗报错。
- **单词**：287 词完整词库（词性、英美音标、中英文释义、3 条双语例句、
  记忆提示、同义词/反义词）。列表支持搜索、字母/顺序排序、按掌握状态与收藏筛选；
  详情页单词头上滑缩小钉顶；学习模式一次一词、释义分阶段显示、认识/不认识；
  间隔复习（简化 SM-2：1 / 3 / 7 / 15 / 30 天，连续认识 4 次视为掌握）；
  收藏；随机抽卡。发音用 Android 系统 TTS，界面明确标注“系统合成发音”，
  没有任何真人录音。
- **早报**：新能源行业早报，只含储能 / 光伏 / 风电三个板块。
  按日期倒序、可按分类筛选；详情为长文阅读（字号可调、深色即夜间模式）；
  收藏、删除单条、删除整期；正文全文存本地数据库，离线可读。
- **设置**：语言（跟随系统 / 中文 / English）、浅色 / 深色 / 跟随系统、字号、自动同步开关、同步配置、
  离线内容统计、发音开关、数据备份与恢复（导出/导入 JSON，恢复前校验）、关于。

## 双语说明（中英切换）

- 设置页 → 语言：**跟随系统 / 中文 / English** 三档，默认跟随系统
  （系统语言为英文时用英文，其余一律用中文）。选择后立即生效，
  存在本地 SQLite `settings` 表的 `language` 键（`system` / `zh` / `en`），
  重启 App 后保持。
- 双语只覆盖 **App 界面文案**（导航、按钮、提示、空状态、设置项、同步提示等），
  全部走 `lib/presentation/l10n.dart`（`AppStrings` zh/en 两套 map +
  `AppLanguage` + 本地化 helpers），界面上不留硬编码中文；
  `test/l10n_test.dart` 会断言两套文案的 key 完全一致，缺 key 先在测试里失败。
- **单词内容与早报新闻不翻译**：单词本身就是中英对照的学习内容（中英文释义、
  双语例句、记忆提示），保持原样；早报是中文资讯原文，机器翻译会失真、
  也可能编造内容，所以正文、标题、来源一律保持中文原文，
  只有早报页的界面文案（筛选、按钮、提示）会随语言切换。
- 实现是手写轻量本地化，**没有引入 flutter_localizations 或其他新依赖**：
  全部界面文案由 `l10n.dart` 提供；框架自带的少量文案（如返回按钮提示）
  保持英文默认值，这是有意的取舍，不影响使用。

## 离线优先（Offline First）

- 所有核心数据存本地 SQLite（sqflite）：`vocabulary`、`learning_records`、
  `news`、`settings` 四张表。选 sqflite 而不用 drift：依赖少、无代码生成、
  CI 构建步骤简单，出问题易定位。
- 首次启动从 `assets/data/` 的种子数据导入；之后增量更新绝不覆盖学习进度与收藏。
- 断网、同步失败都不能丢数据、不能阻塞启动；首页不等网络请求。

## 种子数据（真实内容，无编造）

- 词库：`assets/data/words-1.json`、`words-2.json`、`words-3.json`
  （seq 1–100 / 101–200 / 201–287；单个 words.json 301KB 超 GitHub
  单文件接口 128KB 上限，故拆成 3 个文件，内容与顺序不变），287 词，顺序与
  `~/workspace/goals/goal-3/hidden_files/cet6-vocab.md` 一致（已用
  `tools/validate_data.py` 校验：数量 287、无重复、顺序一致、每词字段完整）。
  其中 108 dilemma、109 pragmatic、110 reluctant 按聊天推送原文；
  其余 284 词沿用单词空间已生成的完整词条（音标、释义、3 条双语例句、记忆提示），
  仅补了 reluctant 缺失的英文释义。
- 早报：`assets/data/briefings.json`，三期全文：
  2026-12-27（7 条）、2026-12-28（11 条）、2026-12-29（11 条），
  每条含标题、正文要点、来源、发布时间、原文链接（多链接的保留在 `extra_urls`）。

## 同步（关键：如实说明）

App 支持两种真实同步方式，详见 [`docs/sync-format.md`](docs/sync-format.md)：

1. **同步 URL**：从可配置地址拉取 `updates.json`。**默认留空**——未配置时
   App 不发起任何同步请求。不要在代码里写一个会 404 的假默认 URL。
2. **文件导入**：设置页 → 同步 → 文件导入，选择本机上的 `updates.json`。

同步按 `id` 去重，只插入新内容；失败保留旧数据并显示最后成功同步时间。

**待用户做的事**：提供一个稳定的公开地址（建议用本仓库的 GitHub raw 地址，
如 `https://raw.githubusercontent.com/<用户名>/newsworld/main/updates/updates.json`），
由 RR 填入设置页；之后每日 07:09 单词、07:30 早报的更新文件由 RR 负责生成并更新到该地址。

## 安装（手机）

1. 在 GitHub 上新建仓库（例如 `newsworld`），把本项目推上去。
2. 打开仓库的 **Actions** → **Build APK** → 等构建变绿。
3. 在该次运行的 **Artifacts** 里下载 `newsworld-apk`（内含 `app-release.apk`），
   传到手机上安装。首次安装需允许“安装未知应用”。
4. 打开 App：首次启动自动导入 287 词与三期早报，全程离线可用。
5. 在设置页填入同步地址（见上），或以后收到 `updates.json` 时用文件导入。

## 本地开发

```bash
# 需要 Flutter 3.35.4 stable + JDK 17（见 docs/build-notes.md）
flutter pub get
python3 tools/validate_data.py   # 校验种子数据
flutter analyze
flutter test
flutter build apk --release     # 产物：build/app/outputs/flutter-apk/app-release.apk
```

## 数据备份与恢复

- 设置页 → 导出备份：生成 JSON 写到应用文档目录（页面会显示完整路径），
  自行把文件拷出来保存。
- 导入恢复：选择备份 JSON，App 先校验格式（`format == newsworld-backup`），
  再在事务内整体替换；校验失败或中途失败时原数据不动。

## 项目结构

```
lib/
  main.dart                  # 入口 + 底部导航（首页 / 单词 / 早报）
  domain/models.dart         # 词条、早报、SM-2、同步格式（纯 Dart，可单元测试）
  data/app_database.dart     # sqflite：建表、种子导入、增量同步、备份恢复
  services/
    sync_service.dart        # URL 拉取 + 文件导入同步
    tts_service.dart         # Android 系统 TTS（标注系统合成发音）
  presentation/
    theme.dart               # Premium Minimalism + Editorial 设计系统 + AppSettings（含语言偏好）
    l10n.dart                # 中英双语：AppStrings zh/en 两套文案 + AppLanguage + 日期/问候 helpers
    app_state.dart           # 全局状态（只读本地启动，不等网络）
    pages/                   # home_page / words_page / briefing_page / settings_page
    widgets/common.dart      # 共用组件（单词详情正文、分类 chip 等）
assets/data/
  words-1.json             # 287 词种子数据（seq 1–100）
  words-2.json             # 287 词种子数据（seq 101–200）
  words-3.json             # 287 词种子数据（seq 201–287）
  briefings.json             # 三期早报种子数据
test/
  seed_data_test.dart        # 种子数据校验（Dart 侧）
  sm2_and_sync_test.dart     # SM-2 与同步格式单元测试
  l10n_test.dart             # 双语测试：zh/en key 一一对应、参数替换、语言解析
tools/validate_data.py       # 种子数据校验（Python 侧）
docs/
  sync-format.md             # updates.json 格式与合并规则
  build-notes.md             # 构建记录（本地/CI）
.github/workflows/build-apk.yml   # Flutter stable + JDK 17，构建 APK 并上传 Artifact
```
