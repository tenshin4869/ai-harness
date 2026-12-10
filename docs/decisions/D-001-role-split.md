---
id: D-001
status: active
date: 2026-12-10
supersedes: []
superseded_by: null
---

# D-001 役割分担：Claude が司令塔とレビュー、Codex が実装

## 決定
Claude（Opus/Sonnet）が仕様・計画・判断・レビュー・テスト実行を担い、Codex（GPT）が実装と計画への敵対的レビューを担う。画像生成は ChatGPT（GPT Image）。

## 理由
実装は最もトークンを使う工程なので ChatGPT 側の使用量に回す。書いた者と確かめる者を別ファミリーにする。

## 却下した代替案
- Claude が実装し Codex がレビューする逆の分担（初期案）。使用量配分の点で不利。
