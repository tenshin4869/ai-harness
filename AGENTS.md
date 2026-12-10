# AGENTS.md — ai-harness リポジトリ

このリポジトリはハーネス（エージェント運用一式）そのものです。ここで作業するエージェントは次に従ってください。

## 目次
- 設計：`docs/DESIGN.md`（大きな変更の前に該当章を読む）
- 現在地：`docs/CURRENT.md`
- 決定記録：`docs/decisions/`（`status: active` のものだけが有効）

## 規則
- スキルは `global/skills/<name>/SKILL.md`。frontmatter の `description` には「いつ使うか」を具体的に書く。「PROACTIVELY」「MUST」などの強調は使わない。
- エージェント定義は `global/claude/agents/*.md`。モデルは `opus` / `sonnet` / `haiku` のエイリアスで書く（固有の版番号を書かない）。
- フックとスクリプトは Node（ESM, `.mjs`）で書き、外部依存を入れない。Windows のパス（`\`）を `/` に正規化して扱う。
- 個人情報（ユーザー名、メールアドレス、絶対パス）をコミットしない。パスは `~` か `%USERPROFILE%` で書く。
- モデル名・価格を本文に直書きしない。必要なら `docs/DESIGN.md` の 1 か所で管理する。

## 検証
- `node scripts/selftest.mjs` で全フックとスクリプトの基本動作を確認する。
- 文書の変更後は `node global/skills/check-stale-refs/scripts/check-stale-refs.mjs .` を実行する。

## 方針転換
- 方針を変えるときは `docs/decisions/` に新しい決定を書き、古い決定の `status` を `superseded` にする。過去の経緯は決定記録にだけ書く。
