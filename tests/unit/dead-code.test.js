// 죽은 코드 검사 (2026-12-01 사용자 결정 "모든 세션에서 죽은 코드 지워") — src/ 에
//  1) 쓰지 않는 import  2) 어디서도(다른 파일·같은 파일) 안 쓰는 export  3) 안 쓰는 최상위 함수·상수  가 있으면 실패
// '쓴다' = src·tests·tools·docs/drafts·desktop 의 어느 파일이 import 하거나, 같은 파일 안에서 부름 (주석 속 이름은 안 셈)
import { describe, it, expect } from 'vitest';
import { readFileSync, readdirSync, statSync, existsSync } from 'node:fs';
import { join, dirname, normalize } from 'node:path';

const walk = (d, ext = /\.(c|m)?js$/) =>
  !existsSync(d) ? [] : readdirSync(d).flatMap((n) => {
    const p = join(d, n);
    if (n === 'node_modules' || n === 'dist') return [];
    return statSync(p).isDirectory() ? walk(p, ext) : ext.test(n) ? [p] : [];
  });
const strip = (t) => t.replace(/\/\*[\s\S]*?\*\//g, '').replace(/(^|[^:'"`])\/\/.*$/gm, '$1');
const esc = (s) => s.replace(/[$]/g, '\\$');
const SRC = walk('src');
const USERS = [...new Set([...SRC, ...walk('tests'), ...walk('tools'), ...walk('docs/drafts'), ...walk('desktop')])];
const text = Object.fromEntries(USERS.map((f) => [f, readFileSync(f, 'utf8')]));

// 다른 파일이 import 하는 이름 (파일 → 이름 집합, '*' = 전부)
const imported = Object.fromEntries(SRC.map((f) => [f, new Set()]));
const IMP = /(?:import|export)\s+(?:([\w*{}\s,$]+?)\s+from\s+)?['"]([^'"]+)['"]|import\(\s*['"]([^'"]+)['"]\s*\)/g;
for (const [u, t] of Object.entries(text)) {
  for (const m of t.matchAll(IMP)) {
    const spec = m[2] || m[3];
    if (!spec.startsWith('.')) continue;
    const base = normalize(join(dirname(u), spec));
    const tgt = [base, `${base}.js`, join(base, 'index.js')].find((c) => imported[c]);
    if (!tgt) continue;
    const names = m[1];
    if (m[3] || !names || names.includes('*')) {
      imported[tgt].add('*');
      continue;
    }
    for (const part of names.match(/\{([^}]*)\}/g) || []) for (const n of part.slice(1, -1).split(',')) if (n.trim()) imported[tgt].add(n.trim().split(/\s+as\s+/)[0]);
    if (names.split('{')[0].replace(',', '').trim()) imported[tgt].add('default');
  }
}

describe('죽은 코드 없음 (2026-12-01 사용자 결정)', () => {
  it('src 의 import 는 모두 쓰인다', () => {
    const bad = [];
    for (const f of SRC) {
      const t = text[f];
      for (const m of t.matchAll(/^import\s+([\s\S]+?)\s+from\s+['"][^'"]+['"];?$/gm)) {
        const rest = strip(t.replace(m[0], ''));
        const names = [...(m[1].match(/\{([^}]*)\}/g) || []).flatMap((p) => p.slice(1, -1).split(',').map((n) => n.trim().split(/\s+as\s+/).pop()))];
        const d = m[1].split('{')[0].replace(/,\s*$/, '').trim();
        if (d) names.push(d.replace(/^\*\s+as\s+/, ''));
        for (const n of names.filter(Boolean)) if (!new RegExp(`\\b${esc(n)}\\b`).test(rest)) bad.push(`${f}: ${n}`);
      }
    }
    expect(bad).toEqual([]);
  });

  it('src 의 export·최상위 함수·상수는 어딘가에서 쓰인다', () => {
    const bad = [];
    for (const f of SRC) {
      if (f.endsWith('main.js')) continue;
      const body = strip(text[f]);
      for (const m of text[f].matchAll(/^(export\s+(?:default\s+)?)?(?:async\s+)?(?:function\*?\s+|class\s+|const\s+|let\s+)([\w$]+)/gm)) {
        const [, exp, n] = m;
        if (exp && (imported[f].has('*') || imported[f].has(n) || (exp.includes('default') && imported[f].has('default')))) continue;
        const local = (body.match(new RegExp(`\\b${esc(n)}\\b`, 'g')) || []).length - 1;
        if (local < 1) bad.push(`${f}: ${n}`);
      }
    }
    expect(bad).toEqual([]);
  });
});
