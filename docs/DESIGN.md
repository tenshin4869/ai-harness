# ハーネス設計書：Claude 司令塔 × Codex 実装（開発・研究用）

版：v0.2（2026-12-10、9〜11 章を追加）／状態：**レビュー待ち（未構築）**
前提：Claude は Opus 5.5 / Sonnet 5.5 / Haiku 5.5（Fable なし）。ChatGPT は Codex（GPT-6.2 Sol / GPT-6.3 Astra）と GPT Image。Gemini は 4 Neon が利用可（Carbon は不可）。Windows 11。
根拠ノート：`research_notes/Claude ChatGPT連携ハーネス設計/`、`research_notes/ハーネスのエージェントとチーム設計/`

---

## 0. 設計方針（5 か条）

1. **書いた者と確かめる者を別のモデルファミリーにする。** Codex（GPT）が書き、Claude が確かめる。Claude が書いた計画や論文は Codex が批判する。
2. **受け渡しはファイルで行う。** 計画、タスクの指示書、実装報告、レビュー結果、台帳はすべてファイル。会話の記憶に頼らない（superpowers、ECC）。
3. **完了は証拠で判定する。** テスト結果、`reproduce.sh`、証拠ファイル。エージェントの「できました」は証拠にしない。
4. **モデルは工程と難度で決める。** 最上位モデルは計画と最終判断だけ。失敗したら上げる。
5. **小さく始めて、効かない部品は外す。** エージェントは 10 前後まで。月 1 回、1 つずつ外して効果を確かめる。

## 1. モデル方針

### 1.1 Claude 側

| 用途 | モデル | 理由 |
|---|---|---|
| 司令塔（本体セッション）：計画、判断、最終レビュー | **Opus 5.5**（計画は effort high、レビューは medium） | Fable が使えないので Opus が上限 |
| 探索、タスクごとのレビュー、文献スクリーニング | **Sonnet 5.5** | 下記 1.3 |
| 機械的な振り分け（yes/no 判定、ファイル一覧、整形） | Haiku 5.5 | Anthropic 公式 code-review プラグインも Haiku はこの用途だけ |

### 1.2 Haiku ではなく Sonnet を探索に使う理由

- superpowers は「**ターン数はトークン単価に勝る**」としています。最安モデルはターン数が 2〜3 倍になり、結果的に安くならない。そのためレビュー役の下限を中位モデルにしています。
- Claude Code 組み込みの Explore サブエージェントは、以前の Haiku から**現在は Opus が既定**に変わりました（公式ドキュメント、2026-12 確認）。
- 探索結果の質は、その後の計画の質を左右します。探索で見落とすと、Opus の計画も Codex の実装も無駄になります。
- 公式の feature-dev プラグインも探索役（code-explorer）は Sonnet です。

### 1.3 Codex 側（難度クラスで決める）

argand（Claude 計画・Codex 実装の実例）にならい、計画の段階で各タスクに**難度クラス**を付け、モデルと effort を機械的に決めます。

| クラス | 例 | Codex（実装） | Claude（レビュー） |
|---|---|---|---|
| A：小さく明確 | 関数追加、テスト追加、設定変更 | Sol / low | Sonnet の task-reviewer |
| B：通常 | 機能 1 つ、複数ファイルの変更 | **Astra / medium** | Sonnet の task-reviewer、最後に Opus が全体レビュー |
| C：難所 | 設計変更、並行処理、セキュリティ、性能、研究の核心部分 | **Astra / high** | Opus が直接レビュー。計画にも Codex の敵対的レビュー |

失敗時の昇格：同じ実装者で最大 2 回やり直し → 3 回目は 1 つ上のクラス（A → B、B → C）の新しい実装者 → それでも駄目なら**計画を書き直す**（superpowers、argand）。

GPT-6.3 世代での見直し（D-005、2026-12）：GPT-6.3 Astra は Plus/Pro/Business での使用量が 6.2 Astra の約 3 倍になった。そのため、開発の大半を占める B と計画レビューを Astra / medium に移し、やり直しとレビューの往復を減らす。A は Sol で十分で、使用量の上限に当たって C が止まるのを避けるため Sol に残す。6.3 世代の Sol はまだない（2026-12-14 時点）。Codex の Persistent mode（1 つの依頼に数時間以上かける）は既定にしない。Windows のサンドボックスで Codex がテストを実行できない問題を解決してから、C のタスクで試す。

### 1.4 Gemini 4 Neon の扱い：**既定では使わない（任意の第 3 レビュアー）**

Neon は実力・価格ともに優秀です（LMArena テキストで約 3 位、コーディング系でも上位、API $3/$15 で Opus 5.5 の $4/$20 より安いという集計あり。いずれも集計サイトの数字で一次情報は未確認）。それでも既定の流れには入れません。

- 異なるモデルファミリーによる検証は、Claude と Codex の 2 系統ですでに成立している。
- 3 系統目を足す効果を測った資料は見つからなかった。実践者の使い方は「読み取り専用の追加レビュアー」か「非常に長い PDF やコーパスの読み手」にとどまる。
- 設定ファイル（GEMINI.md、`.gemini/agents/`）とツールがもう 1 つ増え、保守の手間が増える。

使う場面を 2 つに限定します。
1. **論文投稿前・重要なセキュリティ変更の第 3 レビュー**（Claude と Codex の両方が見落とす穴を探す）。
2. **Claude か Codex の使用量が尽きたときの予備**。

Gemini CLI は `.agents/skills/` を読めるので、スキルは共通のまま使えます。フェーズ 4 で実際に試し、採用率を測ってから常用するか決めます。

### 1.5 画像

- 概念図・スライドの挿絵・ポスター：ChatGPT（GPT Image）。下書きは標準品質、最終版だけ最高品質。
- 論文の結果の図・グラフ：**必ずスクリプトで生成**（matplotlib、TikZ）。画像生成モデルでデータの図は作らない（研究不正の防止）。

## 2. サブエージェント構成（Claude 側、9 個）

ECC の 72 個は多すぎます。誤った場面で呼ばれる原因になり、似た役割が重複しています。各ハーネスの中核だけを残し、説明文は「いつ呼ぶか」を具体的に書きます（ECC の「PROACTIVELY」「MUST BE USED」のような押しの強い書き方は使わない）。

### 2.1 開発用（5 個）

| 名前 | モデル | ツール | 役割 | 手本 |
|---|---|---|---|---|
| `explorer` | sonnet | Read, Grep, Glob, 読み取り専用 Bash | 既存コードの調査。関連ファイルと根拠の行番号を `docs/plans/<task>/explore.md` に書く | feature-dev の code-explorer |
| `architect` | opus | Read, Grep, Glob | クラス C のみ。設計案を 2〜3 個出して比較する | ECC architect、feature-dev |
| `task-reviewer` | sonnet | Read, Grep, Glob, Bash（テスト実行） | タスクごとのレビュー。**仕様への適合**と**品質**の 2 つの判定を、記録した基準コミットとの差分から出す | superpowers |
| `final-reviewer` | opus | Read, Grep, Glob, Bash | ブランチ全体のレビュー。バグの発見と検証 | superpowers、公式 code-review（バグ検出は Opus） |
| `security-reviewer` | sonnet | Read, Grep, Glob | 認証・入力処理・秘密情報・依存関係に触れる差分のときだけ呼ぶ | compound-engineering（該当するときだけ起動） |

実装役は Claude のサブエージェントではなく、**Codex を呼ぶスキル `codex-implement`** にします（`codex exec` を worktree 内で workspace-write で実行し、報告ファイルを書かせる）。公式プラグイン `codex-plugin-cc` の `/codex:rescue` も併用可能です。

### 2.2 研究用（4 個）

| 名前 | モデル | ツール | 役割 | 手本 |
|---|---|---|---|---|
| `lit-scout` | sonnet | WebSearch, WebFetch, Bash（OpenAlex / Semantic Scholar スクリプト） | 文献の検索とスクリーニング。候補を `research/lit/candidates.md` に | Anthropic のマルチエージェント研究、claude-scholar |
| `citation-verifier` | sonnet | Bash, Read, WebFetch | **スクリプトで**参考文献の実在を確認し、各引用を裏付ける本文箇所と対応づける | academic-research-skills、Anthropic の citation agent |
| `experiment-auditor` | opus | Read, Grep, Glob, Bash | 実験コードとログを監査する。データ漏洩、評価指標の誤用、結果を見た後での条件選択を探す | CMU の AI Scientist 監査研究（arXiv 2509.08713） |
| `paper-critic` | opus | Read | 論文草稿への査読者役（Devil's Advocate）。**Codex の敵対的レビューと並行して**使う | academic-research-skills、Virtual Lab の Scientific Critic |

Agent Teams（実験的機能）は使いません。再開できず、ヘッドレス実行もできず、Codex が実装する構成と噛み合わないためです。

## 3. 開発チームの流れ

```text
[人] 要望
  │
  ▼
① 仕様（Opus 本体）──── 質問して仕様を固める → docs/specs/<feature>.md
  │                      ★人の承認ゲート（承認なしに実装へ進まない）
  ▼
② 計画（Opus 本体 + explorer、C なら architect）
  │   → docs/plans/<feature>/plan.md
  │     各タスク：入力・出力・受け入れ条件・対象ファイル・難度クラス A/B/C
  ▼
③ 計画レビュー（Codex /codex:adversarial-review、Astra / medium。C は Astra / high）
  │   Opus が指摘の採否を Ruling として ledger.md に記録
  ▼
④ タスクごとのループ（直列。実装者は並列にしない）
  │   基準コミットを記録
  │   → codex-implement：brief.md だけを渡す（計画全体は渡さない）
  │       Codex は worktree で実装・テスト → report.md
  │   → task-reviewer（Sonnet）：仕様適合 / 品質の 2 判定
  │   → 不合格なら修正（最大 2 回）→ 3 回目は 1 つ上のクラス → なお駄目なら計画を書き直す
  ▼
⑤ 最終レビュー（final-reviewer = Opus、該当時 security-reviewer）
  │   指摘はまとめて 1 回で修正（Codex）
  ▼
⑥ 振り返り（compound）：繰り返し出た指摘を フック / スキル / AGENTS.md に昇格
  ▼
⑦ PR 作成（マージは人）
```

ハードルール（フックで強制。ChechiDev のハーネスから採用）：
- 実装者は受け入れテストを編集できない。
- 実装者は brief に書かれた対象ファイル以外を変更できない。
- コミットは Claude（司令塔）だけが行う。
- テスト・型チェックが通った記録（green record）がなければ完了にしない。

## 4. 研究チームの流れ

claude-scholar の 7 段階と ARIS（Claude が実行、GPT がレビュー）を手本にします。

```text
① 問い ─ 研究課題と仮説（Opus + 人）→ research/question.md
② 文献 ─ Claude Research と ChatGPT Deep Research を並列実行
          + lit-scout → citation-verifier（スクリプトで実在確認）
          → research/lit/review.md（引用は全件検証済みのみ）
③ 事前登録 ─ 実験条件・評価指標・分析方法を結果を見る前に固定
          → research/preregistration.md
          Codex の敵対的レビュー（Astra）で穴を探す。★人の承認ゲート
④ 実装 ─ 開発チームの流れ④でCodexが実装（実験コード）
⑤ 実行 ─ 実行ごとに run ID・コミット・設定・ログを記録 → research/experiment-log.md
⑥ 分析 ─ 表と図はスクリプトのみで生成 → research/claims.json に
          {id, claim, code_ref, run_id, result_ref, reproduced}
          experiment-auditor（Opus）+ Codex レビュー（コードとログを見る。草稿だけ見ない）
⑦ 執筆 ─ Claude が草稿 → paper-critic（Opus）と Codex 敵対的レビューを並行
          （投稿前のみ任意で Gemini Neon を第 3 レビュアーに）
⑧ 完了 ─ reproduce.sh で全主張の数値が再生成できること。★人の最終承認
```

研究の品質ルール：
- 参考文献の実在確認は LLM ではなくスクリプト（OpenAlex / Semantic Scholar / arXiv API）で行う。
- 結果を見た後で分析条件を変えたら、`preregistration.md` に変更理由と日時を残す。
- レビューは草稿だけでなく、コードとログも見る（CMU の監査研究では問題はコードとログにしか現れなかった）。
- GPT Image で作るのは概念図だけ。

## 5. 各ハーネスから何を借りるか

| 借りるもの | 出典 |
|---|---|
| 設計文書の承認ゲート、タスク単位の brief / report ファイル、2 判定レビュー、修正ループの上限と昇格、ledger と Ruling | obra/superpowers |
| 難度クラス A/B/C によるモデル・effort の決定、3 巡で計画書き直し | argand PR #110 |
| 該当時だけ起動する専門レビュアー、振り返り（compound）で学びを残す、他社モデルは敵対的レビューに使う | compound-engineering |
| 探索役・設計役・レビュー役の分担、バグ検出は Opus・振り分けは Haiku | Anthropic 公式 feature-dev / code-review |
| セッション引き継ぎファイル、MCP 最小方針、research コンテキスト、文献レビュースキル | ECC |
| 実装者の権限制限（受け入れテスト編集禁止、対象外ファイル禁止、コミット禁止）、green record | ChechiDev/.claude-codex-harness |
| 研究の 7 段階、Claim Ledger、引用検証 | claude-scholar、academic-research-skills |
| 実行者とレビュアーを別ファミリーに、レビューは毎回新しいスレッドで | ARIS |
| AGENTS.md は 100〜200 行の目次、計画と意思決定ログをリポジトリに置く | OpenAI「Harness engineering」、Claude Code 公式 |

**借りないもの**：ECC の 72 エージェントと言語別ルール群、GateGuard、常時動く学習フック（Windows で不具合）、Agent Teams、review gate の常時起動、BMAD の人格（名前付きペルソナ）。

## 6. ファイル構成

```text
%USERPROFILE%\
├─ .claude\
│   ├─ CLAUDE.md                 # 個人の流儀。60〜100 行（現行版から古い助言を削る）
│   ├─ settings.json             # deny ルール、最小限のグローバルフック
│   ├─ agents\                   # 9 個（explorer, architect, task-reviewer, final-reviewer,
│   │                            #   security-reviewer, lit-scout, citation-verifier,
│   │                            #   experiment-auditor, paper-critic）
│   └─ skills → (junction) %USERPROFILE%\.agents\skills
├─ .agents\skills\               # Claude・Codex・Gemini 共通の正本
│   ├─ codex-implement\          # brief を渡して Codex に実装させ、report を回収
│   ├─ codex-review\             # 読み取り専用の Codex レビュー（並列可）
│   ├─ dev-workflow\             # 上記①〜⑦の手順書
│   ├─ research-workflow\        # 上記研究①〜⑧の手順書
│   ├─ verify-citations\         # OpenAlex / S2 / arXiv 照合スクリプト
│   └─ session-handoff\          # 成功・失敗・未着手を記録（ECC から移植）
└─ .codex\
    ├─ AGENTS.md                 # 実装者としての規則（brief 以外を触らない等）
    └─ config.toml               # 既定 Astra/medium（A は Sol/low、C は Astra/high）

<project>\
├─ AGENTS.md                     # 正本。100〜200 行の目次
├─ CLAUDE.md                     # @AGENTS.md ＋ Claude 固有の注記
├─ docs\specs\  docs\plans\<feature>\{plan,ledger,explore}.md, tasks\<n>\{brief,report,review}.md
├─ research\{question,preregistration,experiment-log}.md, claims.json, lit\, evidence\
├─ reproduce.ps1 / reproduce.sh
└─ .claude\{settings.json, hooks\*.mjs}   # フックは Node（Windows 対策）
```

## 7. 構築の段取り（承認後に着手）

| 段階 | 内容 | 完了条件 |
|---|---|---|
| S0 棚卸し | 現行の `~/.claude` を確認・バックアップ。`/context` で常時読み込み量を計測 | 基準値が記録されている |
| S1 共通の土台 | `.agents/skills` とジャンクション、グローバル CLAUDE.md の整理、Codex CLI と `codex-plugin-cc` の導入、`config.toml` | Claude と Codex が同じスキルを認識 |
| S2 開発チーム | 5 エージェント、`codex-implement` / `codex-review` / `dev-workflow`、文脈管理と方針転換の仕組み（9〜11 章：`handoff`、`pivot`、`ideate`、`fresh-review`、`check-stale-refs`、SessionStart / PreCompact フック）、フック 5〜7 個 | 小さな実プロジェクトで①〜⑦を 1 周回せた |
| S3 研究チーム | 4 エージェント、`research-workflow` / `verify-citations`、研究用テンプレート | 1 つの実験で claims.json と reproduce が通る |
| S4 計測と調整 | 1〜2 週間の使用量とレビュー採用率を記録。Gemini Neon を第 3 レビュアーとして試行 | 既定モデル・effort・Gemini の採否を決定 |

## 8. 未確認事項（構築時に実機で確かめる）

- Codex の Plus/Pro での使用量（モデル ID は 2026-12-14 に実機で確認済み：`gpt-6.2-sol`、`gpt-6.3-astra`。6.3 は CLI 0.177 以上が必要）。
- `codex-plugin-cc` の最終更新が 2026-07 で、最新 Codex と動くか。
- Codex と Gemini CLI がジャンクション越しに `.agents/skills` を読めるか。
- Gemini 4 Neon の公式価格とコンテキスト長（集計サイトの値のみ）。
- 両方の契約プランの正確な上限（まだプラン名を聞けていない）。

---

## 9. 文脈管理：長い会話での品質低下とセッション間の抜け落ちを防ぐ

### 9.1 考え方：「コンテキストは作業台、記憶はファイル」

- 入力が長くなるほど、モデルの性能は下がります（Chroma「Context Rot」2025）。1M トークンの窓で「溢れる」ことはまれになりましたが、Claude Code 公式も、焦点とコストの観点からタスク間の `/clear` を勧めています。2 回訂正しても直らないときは `/clear` してやり直すのが公式の推奨です。
- Anthropic の長時間エージェントの設計、HumanLayer の「意図的な圧縮を頻繁に」、ECC のセッション保存は、どれも同じ結論です。**状態は会話ではなくファイルに置き、会話はいつ捨ててもよいものにする。**
- したがって、会話（コンテキスト）は「作業台」として扱い、残すべきものはすべて下の 4 層のファイルに書き出します。

### 9.2 記憶の 4 層

| 層 | ファイル | 読み込み | 中身 | 書き方 |
|---|---|---|---|---|
| 1. 規則 | `AGENTS.md` | 常時 | 変わりにくい規則、コマンド、目次 | めったに変えない |
| 2. 現在地 | `docs/CURRENT.md`（60 行以内） | 常時（SessionStart フックで注入） | 今の目的、有効な決定の ID、進行中の計画、次の一手、未解決の問い | **毎回書き直す（追記しない）。現在形だけで書く** |
| 3. 作業 | 有効な spec / plan / ledger / brief / `docs/decisions/` の有効なもの | 必要なときだけ | 今の作業の詳細 | ID で参照 |
| 4. 履歴 | `archive/`、`journal/`、廃止・却下された決定 | **既定では読まない** | 過去の案、廃止した計画、セッションの記録 | 追記のみ。消さない |

Claude の自動メモリ（`~/.claude/.../memory/`）には**個人の好みと作業の流儀だけ**を置き、プロジェクトの状態は置きません。プロジェクトの状態をメモリに置くと、方針転換のときに更新し忘れた古い情報が残り続けるためです。

### 9.3 セッションの運用：「1 セッション 1 目的」

- **区切り**：仕様・計画・実装・レビューなど段階が変わるときは、セッションを切り替えます。作業が終わったとき、2 回訂正しても直らないとき、話題が変わったときも同様です。
- **終わるとき**：`/handoff` スキルを実行します。
  - `CURRENT.md` を書き直す。
  - `journal/<日付>.md` に追記する：うまくいったこと（証拠付き）、試して駄目だったことと理由、まだ試していないこと、次の一手。
  - そのあと `/clear` するか、新しいセッションを開きます。
- **始めるとき**：SessionStart フックが `CURRENT.md` を注入します。Claude は `git log -10` を確認し、テストを 1 回実行してから作業に入ります（Anthropic の起動ルーチン）。
- **圧縮**：自動圧縮に任せきりにしません。PreCompact フックで先に `/handoff` 相当の内容をファイルに書き出し、圧縮で情報が抜けても復元できるようにします。手動の `/compact` には「何を残すか」を指示します。
- **騒がしい作業は外に出す**：ログの読解、大量の検索、文献の一次スクリーニングはサブエージェントに任せ、要約だけを本体に戻します。
- **Codex は毎回まっさら**：実装はタスクごとに新しい `codex exec` で、渡すのは `brief.md` だけです。レビューも毎回新しいスレッドで行います（ARIS）。前のタスクの会話を引きずりません。

## 10. 方針転換：過去の計画や設計を簡単に変えられるようにする

### 10.1 正本は 1 か所、参照は ID で

- 要件 `REQ-xxx`、決定 `D-xxx`、アイデア `IDEA-xxx`、計画 `PLAN-xxx` に ID を振ります。同じ事実を複数の文書に書かず、ID で参照します。
- 方針が変わったら、ID を grep すれば影響範囲が機械的に分かります。

### 10.2 決定記録（ADR 方式）

`docs/decisions/D-012-<短い名前>.md` に 1 決定 1 ファイルで書きます。

```yaml
id: D-012
status: active        # proposed / active / superseded / rejected
date: 2026-12-10
supersedes: [D-004]
superseded_by: null
```

本文は「決定」「理由」「却下した代替案と理由」だけを短く書きます。決定記録の本文は書き換えず、変えるのは status だけです。新しい方針は新しい決定として書きます。

### 10.3 `/pivot` スキル：方針転換の手順

| 規模 | 例 | 手順 |
|---|---|---|
| 小 | タスクの順序、実装方法の変更 | 計画を直接編集し、ledger に Ruling を記録 |
| 中 | 要件の追加・変更 | 決定記録を作り、spec を編集。計画は影響部分を作り直す |
| 大 | 目的・仮説・アーキテクチャの変更 | 下の全手順 |

大きな方針転換の手順：
1. 人と変更内容を確認し、新しい決定 `D-xxx` を作る。古い決定は `superseded` にする。
2. **影響分析**：廃止した ID をスクリプトで grep し、影響を受ける spec、計画、コード、`claims.json` の一覧を作る。
3. 古い spec、計画、アイデアは `git mv` で `archive/` に移し、先頭に「**廃止：D-xxx により置き換え。参照しないこと**」と書く。
4. `CURRENT.md` を**ゼロから書き直す**。
5. 計画は直さず、**現在の spec から新しく作り直す**。古い計画に継ぎ足すと、廃止した前提が残るためです。
6. 研究の場合：事前登録の変更記録を書き、影響を受ける主張を `claims.json` で無効にする。
7. 自動メモリと `lessons.md` から、廃止した方針を前提にした記述を削除する。
8. `/clear` し、新しいセッションで再計画する。

すべて git の履歴と `archive/` に残るので、元に戻すのも簡単です。

## 11. 廃止した考えに引っ張られないようにする

### 11.1 現在形の正本、履歴は隔離

- `CURRENT.md`、spec、計画は**現在の方針だけを現在形で書きます**。「以前は X だったが」とは書きません。経緯は決定記録にだけ書きます。
- `archive/` と `journal/` は Claude の設定で `ask` 権限にします（`permissions.ask: ["Read(archive/**)", "Read(journal/**)"]`）。読もうとすると承認を求められるので、**意図せずに過去案が文脈に入るのを防ぎ**つつ、必要なときは承認すれば読めます。Codex 側は `AGENTS.md` に「archive と journal は読まない」と書き、実装には brief だけを渡します。

### 11.2 クリーンルームでのアイデア出し（`/ideate` スキル）

アイデア出しや設計の検討は、過去の議論が残った会話の中では行いません。

1. **白紙で発散**：新しいサブエージェント（Opus）と Codex（Astra）に、それぞれ `problem.md` だけを渡します。中身は目的、制約、評価基準だけで、過去の案や却下した案は**渡しません**。2 つのモデルファミリーが互いを見ずに案を出すので、多様性も確保できます。
2. **後から照合**：別の手順で、出てきた案を却下済みの決定（`status: rejected`、理由付き）と照合します。単に除外するのではなく、「却下した理由は今の条件でもまだ成り立つか」を確かめます。条件が変わっていれば、過去に却下した案が復活してもかまいません。
3. **人が選ぶ**：残った案を人が選び、決定記録にします。

却下した案を最初から渡すと、それを避けようとする方向にも引っ張られます。そのため「白紙で出す」と「履歴と照合する」の 2 段階に分けています。

### 11.3 古い考えが残っていないかの点検

- **機械的な点検**：`check-stale-refs` スクリプトで、有効な文書（`CURRENT.md`、spec、計画、`AGENTS.md`）に `superseded` / `rejected` の ID が残っていないかを調べます。方針転換の後と PR の前に実行します。
- **新しい目での点検**（`/fresh-review` スキル）：新しいセッションで、`CURRENT.md`、spec、計画だけを読ませ、矛盾や古い前提の残り（目的と合わない計画、廃止した要素への言及）を報告させます。方針転換の後と週 1 回行います。

### 11.4 ファイル構成への追加

```text
<project>\
├─ problem.md                 # アイデア出し用：目的・制約・評価基準のみ
├─ docs\CURRENT.md            # 現在地（60 行以内、毎回書き直す）
├─ docs\decisions\D-xxx-*.md  # 決定記録（status で管理）
├─ archive\                   # 廃止した spec / plan / idea（Read は ask）
└─ journal\<日付>.md          # セッションの記録（Read は ask）

%USERPROFILE%\.agents\skills\
├─ handoff\                   # CURRENT 書き直し + journal 追記
├─ pivot\                     # 方針転換の手順と影響分析スクリプト
├─ ideate\                    # 白紙で発散 → 照合 → 人が選ぶ
├─ fresh-review\              # 新しい目での点検
└─ check-stale-refs\          # 廃止 ID の残りを検出するスクリプト
```

フック：SessionStart（`CURRENT.md` の注入）と PreCompact（引き継ぎの書き出し）を、S2 のフック 3〜5 個に加えます。
