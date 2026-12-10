<#
.SYNOPSIS
  ai-harness のプロジェクト雛形を展開する。既存のファイルは上書きしない。
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\new-project.ps1 -Path C:\work\myproj
  powershell -ExecutionPolicy Bypass -File scripts\new-project.ps1 -Path C:\work\mypaper -Research
#>
param([Parameter(Mandatory = $true)][string]$Path, [switch]$Research)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$Tpl = Join-Path $Repo 'template'
New-Item -ItemType Directory -Force -Path $Path | Out-Null
$Path = (Resolve-Path $Path).Path

$created = 0; $skipped = 0
Get-ChildItem -LiteralPath $Tpl -Recurse -File -Force | ForEach-Object {
  $rel = $_.FullName.Substring($Tpl.Length).TrimStart('\')
  if (-not $Research -and $rel.StartsWith('research\')) { return }
  $dest = Join-Path $Path $rel
  if (Test-Path -LiteralPath $dest) { Write-Host "skip (exists) $rel"; $skipped++ ; return }
  New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
  Copy-Item -LiteralPath $_.FullName -Destination $dest
  $created++
}
$cur = Join-Path $Path 'docs\CURRENT.md'
$utf8 = New-Object Text.UTF8Encoding $false
[IO.File]::WriteAllText($cur, ([IO.File]::ReadAllText($cur, $utf8)).Replace('YYYY-MM-DD', (Get-Date -Format 'yyyy-MM-dd')), $utf8)

if (-not (Test-Path (Join-Path $Path '.git'))) { git -C $Path init -q -b main; Write-Host 'git init' }
Write-Host "created $created, skipped $skipped -> $Path"
Write-Host '次に: AGENTS.md のコマンド欄と .harness/config.json の verify を埋める。'
