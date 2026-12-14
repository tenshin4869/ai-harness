---
id: D-005
status: active
date: 2026-12-14
supersedes: [D-002]
superseded_by: null
---

# D-005 モデル方針（GPT-6.3 世代）：B と計画レビューを Astra に移す

## 決定
Claude 本体は Opus（Fable は利用不可のため上限）。探索・タスクレビュー・文献スクリーニングは Sonnet。Haiku は機械的な振り分けだけ。

Codex は難度クラスで決める。A は Sol / low、B は Astra / medium、C は Astra / high。計画・文書レビューの既定は Astra / medium、`--deep` は Astra / high。失敗 2 回で 1 つ上のクラス（A → B、B → C）へ昇格し、3 巡で計画を書き直す。対応表は `codex-lib.mjs` の `MODELS` だけで管理する。

Codex の Persistent mode は既定にしない。Windows のサンドボックスで Codex がテストを実行できない問題を解決してから、C のタスクで試す。

## 理由
GPT-6.3 Astra（2026-12-11 公開）は、Plus/Pro/Business での使用量が 6.2 Astra の約 3 倍になった。開発の大半を占める B の質が上がると、やり直しとレビューの往復が減り、Claude 側のトークンも減る。A は Sol で十分にこなせており、使用量の上限に当たって C が止まるのを避けるため Sol に残す。

## 却下した代替案
- すべて Astra にする案：管理は単純だが、小さな作業で使用量を消費し、難所で上限に当たるおそれがある。
- 6.2 世代のまま据え置く案：使用量の制約が緩んだ利点を生かせない。

## 確認したこと（2026-12-14）
- `gpt-6.3-astra` は Codex CLI 0.177.4 で応答した。0.175.0 では「ChatGPT アカウントでは未対応」と断られた。
- 6.3 世代の Sol はない。Sol は `gpt-6.2-sol` のまま。

## 見直しの条件
2 週間、タスクごとのモデル・やり直し回数・レビューの指摘数を ledger に記録する。B のやり直しが減らない、または使用量の上限に当たるようなら見直す。
