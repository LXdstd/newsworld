# NewsWorld 同步文件格式（updates.json）

App 通过两种方式同步新内容（见设置页“同步”）：

1. **同步 URL**：App 向配置的 URL 发 GET 请求，取回一个 `updates.json`。
   默认同步地址是本仓库的 GitHub raw 地址
   （`https://raw.githubusercontent.com/LXdstd/newsworld/main/updates/updates.json`），
   由 RR 每天更新（07:09 单词、07:30 早报）；在设置页留空则只用文件导入，App 不发起任何同步请求。
2. **文件导入**：在聊天里收到 `updates.json` 后，用手机文件管理器/分享菜单
   把文件交给 NewsWorld（设置页 → 同步 → 文件导入），选择该文件即可。

## 文件结构

```json
{
  "version": 1,
  "generated_at": "2026-12-30T07:30:00+08:00",
  "words": [
    {
      "id": "humidity",
      "seq": 111,
      "word": "humidity",
      "part_of_speech": "n.",
      "phonetic_uk": "/hjuːˈmɪdəti/",
      "phonetic_us": "/hjuːˈmɪdəti/",
      "meaning_zh": "湿度；潮湿",
      "meaning_en": "the amount of water vapour in the air",
      "examples": [
        {"en": "The humidity is high today.", "zh": "今天湿度很高。"},
        {"en": "High humidity makes the heat feel worse.", "zh": "湿度高会让闷热感更重。"},
        {"en": "This room needs lower humidity.", "zh": "这个房间需要降低湿度。"}
      ],
      "memory_tip": "humid（潮湿的）+ -ity → 湿度。",
      "synonyms": [],
      "antonyms": [],
      "push_date": "2026-12-30"
    }
  ],
  "briefings": [
    {
      "id": "2026-12-30",
      "date": "2026-12-30",
      "theme": "当日主题（一句话）",
      "trend_summary": ["储能：……", "光伏：……", "风电：……"],
      "items": [
        {
          "id": "2026-12-30-1",
          "category": "storage",
          "category_zh": "储能",
          "title": "标题",
          "body": "正文要点（全文要点，必须可离线阅读，不能只给链接）",
          "source": "来源名称",
          "published_at": "2026-12-30",
          "url": "https://example.com/original",
          "extra_urls": []
        }
      ]
    }
  ]
}
```

## 字段规则

- `version`：整数，目前为 1。App 忽略未知的新字段，向后兼容。
- `words` / `briefings`：均可为空数组；缺失时按空数组处理。
- 词条 `id` 即单词本身（小写）；`seq` 为推送顺序号，与
  `assets/data/words-1.json`、`words-2.json`、`words-3.json` 的顺序衔接（2026-12-29 为第 110 词，
  2026-12-30 为第 111 词 humidity，以此类推）。
- 早报 `id` 即日期 `YYYY-MM-DD`；资讯 `id` 为 `<date>-<序号>`。
- `category` 只能是 `storage`（储能）/ `solar`（光伏）/ `wind`（风电）。
- 每条资讯必须有 `title`、`body`、`source`、`url`。
  `body` 是正文要点，保存到本地数据库，离线可读；`url` 只是原文链接补充。

## 合并规则（App 端，写死在代码里）

- 按 `id` 去重：已存在的词条/资讯不重复插入。
- 绝不覆盖已有数据：同步只做 INSERT（不存在才插），
  不更新已有行的释义、收藏状态与学习进度。
- 失败保留旧数据：网络失败、HTTP 非 200、JSON 解析失败时，
  本地数据原样保留，界面显示“同步失败，已保留旧数据”与最后成功同步时间。
- 同步成功后更新“最后成功同步时间”。

## 同步地址说明

- 默认同步 URL 为空，需用户提供稳定的公开地址后由 RR 填入
  （建议：本仓库的 GitHub raw 地址，如
  `https://raw.githubusercontent.com/<用户名>/newsworld/main/updates/updates.json`）。
- 在填入之前，App 不会向任何地址发起同步请求；不要在代码里写一个会 404 的假默认 URL。
- 每日更新节奏：单词每天 07:09 一词、早报每天 07:30 一期，
  由 RR 负责生成 `updates.json` 并更新到该地址。
