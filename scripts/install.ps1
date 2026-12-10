<#
.SYNOPSIS
  ai-harness のグローバル設定をインストールする。既定はドライラン（何も変更しない）。
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\install.ps1          # 予定の表示だけ
  powershell -ExecutionPolicy Bypass -File scripts\install.ps1 -Apply   # 実行
#>
param([switch]$Apply)
$ErrorActionPreference = 'Stop'

$Repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$HomeDir = $env:USERPROFILE
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$Backup = Join-Path $HomeDir ".ai-harness-backup\$Stamp"
$ClaudeDir = Join-Path $HomeDir '.claude'
$CodexDir = Join-Path $HomeDir '.codex'
$AgentsDir = Join-Path $HomeDir '.agents'

function Say($msg) { Write-Host $msg }
function Do-Step($desc, [scriptblock]$action) {
  if ($Apply) { Say "[apply] $desc"; & $action } else { Say "[plan]  $desc" }
}
function Backup-Item($path) {
  if (Test-Path -LiteralPath $path) {
    $rel = $path.Substring($HomeDir.Length).TrimStart('\')
    $dest = Join-Path $Backup $rel
    Do-Step "backup $path -> $dest" {
      New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
      $item = Get-Item -LiteralPath $path -Force
      if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { $item.Delete() }  # 既存のリンクは消すだけ
      else { Move-Item -LiteralPath $path -Destination $dest }
    }
  }
}
function Link-Dir($link, $target) {
  Backup-Item $link
  Do-Step "junction $link -> $target" {
    New-Item -ItemType Directory -Force -Path (Split-Path $link) | Out-Null
    New-Item -ItemType Junction -Path $link -Target $target | Out-Null
  }
}

Say "ai-harness: $Repo"
if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw 'Node.js が見つかりません' }

# 1. skills（Claude / Codex / Gemini 共通）と agents
Link-Dir (Join-Path $AgentsDir 'skills') (Join-Path $Repo 'global\skills')
Link-Dir (Join-Path $ClaudeDir 'skills') (Join-Path $Repo 'global\skills')
Link-Dir (Join-Path $ClaudeDir 'agents') (Join-Path $Repo 'global\claude\agents')

# 2. ~/.claude/CLAUDE.md は harness の CLAUDE.md を取り込む 1 行にする
$claudeMd = Join-Path $ClaudeDir 'CLAUDE.md'
$src = (Join-Path $Repo 'global\claude\CLAUDE.md')
if ($src.StartsWith($HomeDir)) { $import = '@~/' + $src.Substring($HomeDir.Length).TrimStart('\').Replace('\', '/') }
else { $import = '@' + $src.Replace('\', '/') }
Backup-Item $claudeMd
Do-Step "write $claudeMd ($import)" {
  [IO.File]::WriteAllText($claudeMd, "$import`n`n# 個人メモ（harness 外。必要なら下に追記）`n", (New-Object Text.UTF8Encoding $false))
}

# 3. ~/.claude/settings.json にフックを統合（既存の設定は保持）
$settings = Join-Path $ClaudeDir 'settings.json'
if (Test-Path $settings) {
  Do-Step "backup $settings (copy)" {
    New-Item -ItemType Directory -Force -Path (Join-Path $Backup '.claude') | Out-Null
    Copy-Item $settings (Join-Path $Backup '.claude\settings.json')
  }
}
if ($Apply) { node (Join-Path $Repo 'scripts\merge-settings.mjs') $settings $Repo }
else { Say '[plan]  merge hooks into settings.json:'; node (Join-Path $Repo 'scripts\merge-settings.mjs') $settings $Repo --dry-run }

# 4. Codex の個人共通指示
$codexAgents = Join-Path $CodexDir 'AGENTS.md'
Backup-Item $codexAgents
Do-Step "copy global\codex\AGENTS.md -> $codexAgents" {
  New-Item -ItemType Directory -Force -Path $CodexDir | Out-Null
  Copy-Item (Join-Path $Repo 'global\codex\AGENTS.md') $codexAgents
}

Say ''
if ($Apply) { Say "完了。バックアップ: $Backup" } else { Say 'ドライランでした。実行するには -Apply を付けてください。' }
Say '手動で行うこと: global\codex\config.example.toml を参考に ~/.codex/config.toml の model / effort を確認する。'
