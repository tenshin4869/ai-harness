#!/usr/bin/env node
// Merge ai-harness hook definitions into a Claude settings.json (idempotent).
// Usage: node merge-settings.mjs <settings.json> <harnessDir> [--dry-run]
// Existing settings are kept. Previously installed ai-harness hooks (commands containing "/global/claude/hooks/") are replaced.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const [settingsPath, harnessDirRaw, flag] = process.argv.slice(2);
if (!settingsPath || !harnessDirRaw) { console.error('usage: merge-settings.mjs <settings.json> <harnessDir> [--dry-run]'); process.exit(2); }
const harnessDir = harnessDirRaw.replace(/\\/g, '/').replace(/\/$/, '');
const here = dirname(fileURLToPath(import.meta.url));
const tpl = JSON.parse(readFileSync(join(here, '..', 'global', 'claude', 'settings.hooks.json'), 'utf8').replaceAll('${HARNESS_DIR}', harnessDir));
const cur = existsSync(settingsPath) ? JSON.parse(readFileSync(settingsPath, 'utf8') || '{}') : {};
const isOurs = (h) => /\/global\/claude\/hooks\//.test(h?.command || '');

cur.hooks = cur.hooks || {};
for (const [event, groups] of Object.entries(tpl.hooks)) {
  const kept = (cur.hooks[event] || [])
    .map((g) => ({ ...g, hooks: (g.hooks || []).filter((h) => !isOurs(h)) }))
    .filter((g) => g.hooks.length);
  cur.hooks[event] = [...kept, ...groups];
}
const out = JSON.stringify(cur, null, 2) + '\n';
if (flag === '--dry-run') { console.log(out); process.exit(0); }
writeFileSync(settingsPath, out);
console.log(`merged hooks into ${settingsPath}`);
