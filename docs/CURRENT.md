# CURRENT（現在地）

更新：2026-12-10

## 目的
設計書 v0.2 に沿ってハーネス v0.1 を構築し、GitHub に公開する。その後、実際の開発・研究で試して改良を繰り返す。

## 有効な決定
D-001 役割分担 / D-002 モデル方針 / D-003 Gemini は任意 / D-004 文脈と方針転換の管理

## 進行中
- v0.1 構築（global/、template/、scripts/）

## 次の一手
- install.ps1 のドライランと selftest を通す → GitHub に公開 → 小さな実プロジェクトで dev-workflow を 1 周

## 未解決の問い
- Windows で Codex のサンドボックス内からテストを実行できない（unelevated で 0xC0000142）。elevated が通常の端末から動くか、別の回避策があるかを確かめる
- codex-plugin-cc を併用するか、codex exec ラッパーだけにするか（試用で決める）
- 使用量の実測（Claude / Codex の 1 週間の消費ペース）
