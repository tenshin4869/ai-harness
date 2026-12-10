#!/usr/bin/env node
// Stop: if the working tree has changes, run the project's verify commands from .harness/config.json.
// On failure, exit 2 so Claude keeps working on the fix. Skips when stop_hook_active to avoid loops.
import { execSync } from 'node:child_process';
import { readInput, projectRoot, loadConfig } from './lib.mjs';

const input = await readInput();
if (input.stop_hook_active) process.exit(0);
const root = projectRoot(input);
const cfg = loadConfig(root);
const cmds = (cfg && Array.isArray(cfg.verify)) ? cfg.verify.filter(Boolean) : [];
if (!cmds.length) process.exit(0);

let changed = '';
try { changed = execSync('git status --porcelain', { cwd: root, encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim(); } catch { process.exit(0); }
if (!changed) process.exit(0);

const timeout = (cfg.verifyTimeoutSec || 300) * 1000;
for (const cmd of cmds) {
  try {
    execSync(cmd, { cwd: root, stdio: ['ignore', 'pipe', 'pipe'], timeout, encoding: 'utf8' });
  } catch (e) {
    const out = `${e.stdout || ''}\n${e.stderr || ''}`.trim().split(/\r?\n/).slice(-40).join('\n');
    process.stderr.write(`ai-harness: 検証コマンドが失敗しました: ${cmd}\n${out}\n直してから終えてください（直せない理由があればユーザーに説明してください）。`);
    process.exit(2);
  }
}
