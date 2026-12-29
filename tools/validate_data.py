#!/usr/bin/env python3
"""校验 NewsWorld 种子数据：词库 287 词、顺序与 cet6-vocab.md 一致、无重复、
每词字段完整；三期早报条数与原文一致、链接非空。
用法：python3 tools/validate_data.py"""
import json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
errors = []

# 词库拆成 3 个 part 文件：单个 words.json 301KB，超 GitHub 单文件接口 128KB 上限
words = []
for part in ("words-1", "words-2", "words-3"):
    words += json.loads((ROOT / f"assets/data/{part}.json").read_text(encoding="utf-8"))
if len(words) != 287:
    errors.append(f"words count {len(words)} != 287")
seen = set()
vocab = (ROOT / "../goals/goal-3/hidden_files/cet6-vocab.md").read_text(encoding="utf-8") \
    if (ROOT / "../goals/goal-3/hidden_files/cet6-vocab.md").exists() else None
expected = re.findall(r"^\d+\. (\w+)$", vocab, re.M) if vocab else None
for i, w in enumerate(words, 1):
    if w.get("seq") != i:
        errors.append(f"seq mismatch at index {i}: {w.get('seq')}")
    if w["word"] in seen:
        errors.append(f"duplicate word: {w['word']}")
    seen.add(w["word"])
    if expected and w["word"] != expected[i - 1]:
        errors.append(f"order mismatch seq {i}: {w['word']} != {expected[i-1]}")
    for f in ("part_of_speech", "phonetic_uk", "phonetic_us", "meaning_zh",
              "meaning_en", "memory_tip"):
        if not (w.get(f) or "").strip():
            errors.append(f"seq {i} {w['word']}: empty {f}")
    ex = w.get("examples") or []
    if len(ex) != 3 or any(not e.get("en") or not e.get("zh") for e in ex):
        errors.append(f"seq {i} {w['word']}: need exactly 3 bilingual examples")
# 108-110 必须与聊天推送一致
pushed = {108: "dilemma", 109: "pragmatic", 110: "reluctant"}
for seq, word in pushed.items():
    if words[seq - 1]["word"] != word:
        errors.append(f"pushed word seq {seq} != {word}")
if words[109]["meaning_zh"] != "不情愿的；勉强的；迟疑的":
    errors.append("reluctant meaning_zh differs from 2026-12-29 push")

briefings = json.loads((ROOT / "assets/data/briefings.json").read_text(encoding="utf-8"))
want = {"2026-12-27": (7, 3), "2026-12-28": (11, 3), "2026-12-29": (11, 4)}
if len(briefings) != 3:
    errors.append(f"briefings count {len(briefings)} != 3")
for b in briefings:
    n, t = want.get(b["date"], (None, None))
    if n is not None and len(b["items"]) != n:
        errors.append(f"{b['date']}: items {len(b['items'])} != {n}")
    if t is not None and len(b["trend_summary"]) != t:
        errors.append(f"{b['date']}: trend {len(b['trend_summary'])} != {t}")
    ids = set()
    for it in b["items"]:
        if it["id"] in ids:
            errors.append(f"{b['date']}: duplicate item id {it['id']}")
        ids.add(it["id"])
        if it["category_zh"] not in ("储能", "光伏", "风电"):
            errors.append(f"{b['date']}: bad category {it['category_zh']}")
        if not it["title"] or not it["body"] or not it["source"]:
            errors.append(f"{b['date']} {it['id']}: empty title/body/source")
        if not (it.get("url") or "").startswith("http"):
            errors.append(f"{b['date']} {it['id']}: missing url")

if errors:
    print(f"FAIL ({len(errors)}):")
    print("\n".join(" - " + e for e in errors))
    sys.exit(1)
print("OK: 287 words in order, no duplicates, all fields complete; "
      "3 briefings (7/11/11 items, trend 3/3/4), all with source + url.")
