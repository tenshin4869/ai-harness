# ai-harness

Claude Code を司令塔・レビュアーに、OpenAI Codex を実装者にした、開発と研究のためのハーネス（エージェント運用一式）です。

- **Claude（Opus 5.5 / Sonnet 5.5）**：仕様、計画、判断、レビュー、テストの実行
- **Codex（GPT-6.2 Sol / GPT-6.3 Astra）**：実装、計画への敵対的レビュー
- **ChatGPT（GPT Image）**：概念図などの画像生成
- **Gemini 4 Neon**：既定では使わない。投稿前などの第 3 レビュアー、使用量が尽きたときの予備

設計の全体と根拠は [docs/DESIGN.md](docs/DESIGN.md)、決定の記録は [docs/decisions/](docs/decisions/) にあります。

## 設計の柱

1. **書いた者と確かめる者を別のモデルファミリーにする**（Codex が書き、Claude が確かめる）
2. **受け渡しはファイルで**（spec → plan → brief → report → review）
3. **完了は証拠で判定する**（テスト、`reproduce` スクリプト、green record）
4. **モデルは工程と難度で決める**（難度クラス A/B/C、失敗したら昇格）
5. **会話は捨ててよいもの、状態はファイル**（記憶の 4 層、`CURRENT.md`、`/handoff`）
6. **方針転換を安く、廃止した考えは隔離**（決定記録、`/pivot`、`archive/`、白紙のアイデア出し）

## 構成

```text
global/
  claude/CLAUDE.md        個人共通の指示（~/.claude/CLAUDE.md から @ で取り込む）
  claude/agents/          サブエージェント 9 個
  claude/hooks/           Node 製フック（SessionStart / PreCompact / PreToolUse / Stop）
  claude/settings.hooks.json  ~/.claude/settings.json に統合するフック定義
  codex/AGENTS.md         Codex 用の個人共通指示（実装者としての規則）
  codex/config.example.toml
  skills/                 Claude・Codex・Gemini 共通のスキル（~/.agents/skills の正本）
template/                 新しいプロジェクトの雛形
scripts/
  install.ps1             グローバル設定のインストール（ジャンクションとバックアップ）
  new-project.ps1         雛形をプロジェクトに展開
docs/                     設計書、現在地、決定記録
```

## 前提

- Windows 11（PowerShell 5.1 以上）。macOS / Linux は未検証
- Node.js 20 以上（フックとスクリプトはすべて Node 製）
- Claude Code 2.1.277 以上、Codex CLI（`npm i -g @openai/codex`、`codex login`）
- git

## インストール

```powershell
git clone <this repo> $HOME\projects\ai-harness
cd $HOME\projects\ai-harness
powershell -ExecutionPolicy Bypass -File scripts\install.ps1           # 変更内容を表示するだけ（ドライラン）
powershell -ExecutionPolicy Bypass -File scripts\install.ps1 -Apply    # 実行
```

インストーラが行うこと（既存ファイルは `~/.ai-harness-backup/<日時>/` に退避）：

| 対象 | 方法 |
|---|---|
| `~/.agents/skills` | リポジトリの `global/skills` へのジャンクション |
| `~/.claude/skills` | 同上（Claude と Codex で同じスキルを共有） |
| `~/.claude/agents` | `global/claude/agents` へのジャンクション |
| `~/.claude/CLAUDE.md` | `@<repo>/global/claude/CLAUDE.md` を取り込む 1 行のファイル |
| `~/.claude/settings.json` | フック定義を統合（既存の設定は保持） |
| `~/.codex/AGENTS.md` | `global/codex/AGENTS.md` をコピー |

## 新しいプロジェクトで使う

```powershell
powershell -ExecutionPolicy Bypass -File scripts\new-project.ps1 -Path C:\path\to\project
```

その後、`AGENTS.md` のコマンド欄と `.harness/config.json` の検証コマンドを埋めます。

## 主なスキル

| スキル | 用途 |
|---|---|
| `dev-workflow` | 仕様 → 計画 → Codex 実装 → レビュー → 振り返り → PR |
| `research-workflow` | 問い → 文献 → 事前登録 → 実験 → 分析 → 執筆 → 再現 |
| `codex-implement` / `codex-review` | Codex に brief を渡して実装させる / 読み取り専用レビュー |
| `handoff` | セッション終了時に `CURRENT.md` を書き直し、journal に記録 |
| `pivot` | 方針転換（決定記録、影響分析、アーカイブ、再計画） |
| `ideate` | 白紙で発散 → 却下済みと照合 → 人が選ぶ |
| `fresh-review` / `check-stale-refs` | 古い考えの残りを点検 |
| `verify-citations` | 参考文献の実在をスクリプトで確認 |

## 既知の問題（Windows）

- Codex デスクトップアプリが設定する `[windows] sandbox = "elevated"` は、別のエージェントから CLI を起動するとタイムアウトする。`codex-implement` / `codex-review` は既定で `unelevated` を使う（環境変数 `HARNESS_CODEX_WIN_SANDBOX` で変更可）。
- `unelevated` のサンドボックス内では、Codex が `node` などを起動できない場合がある（0xC0000142）。その場合 Codex は実装だけを行い、テストは Claude 側（`task-reviewer` と本体）で実行する。設計上、完了判定はもともと Claude 側で行う。

## 状態

v0.1。作者自身の開発・研究で試しながら改良中です。使用感と改良の記録は `docs/decisions/` と `docs/CURRENT.md` に残します。

## ライセンス

MIT
