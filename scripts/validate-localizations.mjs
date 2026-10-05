import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { execFileSync } from 'node:child_process';
import assert from 'node:assert/strict';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const resources = path.join(root, 'TrendApp', 'Resources');
const locales = fs.readdirSync(resources).filter(name => name.endsWith('.lproj')).sort();
const tables = new Map();
const tokens = /\/\*[\s\S]*?\*\/|\/\/[^\r\n]*|("(?:\\.|[^"\\])*")\s*=\s*("(?:\\.|[^"\\])*")\s*;/g;
const placeholders = value => (value.match(/%(?:\d+\$)?(?:@|d|ld|lld|f)/g) ?? []).sort();

for (const locale of locales) {
  const file = path.join(resources, locale, 'Localizable.strings');
  execFileSync('plutil', ['-lint', file]);
  const source = fs.readFileSync(file, 'utf8');
  const entries = [...source.matchAll(tokens)].filter(match => match[1]).map(match => [JSON.parse(match[1]), JSON.parse(match[2])]);
  const table = new Map(entries);
  assert.equal(table.size, entries.length, `${locale}: duplicate keys`);
  assert.equal(source.replace(tokens, '').trim(), '', `${locale}: unparsed content`);
  assert(!source.includes('\uFFFD'), `${locale}: invalid Unicode`);
  tables.set(locale, table);
}
const base = tables.get('ko.lproj');
for (const [locale, table] of tables) {
  assert.deepEqual([...table.keys()].sort(), [...base.keys()].sort(), `${locale}: key mismatch`);
  for (const [key, value] of table) {
    assert(value.length > 0, `${locale}: empty translation`);
    assert.deepEqual(placeholders(value), placeholders(base.get(key)), `${locale}: placeholder mismatch: ${key}`);
  }
  console.log(`${locale}: ${table.size} keys; syntax, Unicode, duplicates and formats OK`);
}