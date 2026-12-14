---
id: D-002
status: superseded
date: 2026-12-10
supersedes: []
superseded_by: D-005
---

# D-002 モデル方針：工程と難度で選ぶ

## 決定
Claude 本体は Opus（Fable は利用不可のため上限）。探索・タスクレビュー・文献スクリーニングは Sonnet。Haiku は機械的な振り分けだけ。Codex は難度 A/B は Sol、C は Astra。失敗 2 回で昇格、3 巡で計画を書き直す。

## 理由
最上位モデルを全工程で使うと使用量の上限にすぐ達する。最安モデルはターン数が増えて結局高くつく。

## 却下した代替案
- 探索に Haiku を使う案（ターン数増と見落としのリスク）。
