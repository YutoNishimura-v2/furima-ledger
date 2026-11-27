import assert from 'node:assert/strict';
import test from 'node:test';
import {
  readLedgerSwiftSources,
  readPreviewHtmlPages,
  readPreviewReadme,
} from '../test/helpers/screenshot-sources.mjs';

const JAPANESE_CHAR = /[\u3040-\u309F\u30A0-\u30FF\u4E00-\u9FFF]/u;
const UNIT_ONLY_SEGMENT = /^(?:年|月|円|件)$/u;
const VALUE_OR_SEPARATOR = /^(?:[+\-−]?¥?\d[\d,]*(?:\.\d+)?%?|[ /\s]+)/u;

function decodeHtmlEntities(text) {
  return text
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&nbsp;', ' ');
}

function unescapeSwiftSegment(raw) {
  return raw
    .replaceAll('\\"', '"')
    .replaceAll('\\\\', '\\')
    .replaceAll('\\n', '\n')
    .replaceAll('\\t', '\t');
}

function readSwiftString(source, startIndex) {
  const segments = [];
  let current = '';
  let i = startIndex + 1;
  while (i < source.length) {
    const ch = source[i];
    if (ch === '"') {
      segments.push(unescapeSwiftSegment(current));
      return { segments, nextIndex: i + 1 };
    }
    if (ch === '\\') {
      if (source[i + 1] === '(') {
        segments.push(unescapeSwiftSegment(current));
        current = '';
        i += 2;
        let depth = 1;
        while (i < source.length && depth > 0) {
          const inner = source[i];
          if (inner === '"') {
            const nested = readSwiftString(source, i);
            for (const nestedSeg of nested.segments) segments.push(nestedSeg);
            i = nested.nextIndex;
            continue;
          }
          if (inner === '(') depth += 1;
          else if (inner === ')') depth -= 1;
          i += 1;
        }
        continue;
      }
      current += source.slice(i, i + 2);
      i += 2;
      continue;
    }
    current += ch;
    i += 1;
  }
  return { segments, nextIndex: i };
}

function extractSwiftLiteralSegments(swiftSources) {
  const segments = new Set();
  for (const source of Object.values(swiftSources)) {
    let i = 0;
    while (i < source.length) {
      if (source[i] === '/' && source[i + 1] === '/') {
        const end = source.indexOf('\n', i + 2);
        i = end === -1 ? source.length : end + 1;
        continue;
      }
      if (source[i] === '/' && source[i + 1] === '*') {
        const end = source.indexOf('*/', i + 2);
        i = end === -1 ? source.length : end + 2;
        continue;
      }
      if (source[i] === '"') {
        const parsed = readSwiftString(source, i);
        for (const seg of parsed.segments) {
          if (seg.length > 0) segments.add(seg);
        }
        i = parsed.nextIndex;
        continue;
      }
      i += 1;
    }
  }
  return Array.from(segments).sort((a, b) => b.length - a.length);
}

function extractVisibleJapaneseStrings(html) {
  const body = html
    .replace(/<head\b[\s\S]*?<\/head>/giu, ' ')
    .replace(/<script\b[\s\S]*?<\/script>/giu, ' ')
    .replace(/<style\b[\s\S]*?<\/style>/giu, ' ')
    .replace(/<!--[\s\S]*?-->/gu, ' ');
  const visible = [];
  for (const match of body.matchAll(/>([^<]+)</gu)) {
    const text = decodeHtmlEntities(match[1]).replace(/\s+/gu, ' ').trim();
    if (text && JAPANESE_CHAR.test(text)) {
      visible.push(text);
    }
  }
  return visible;
}

function isDerivedFromSwift(text, swiftSegments) {
  const n = text.length;
  const reachable = new Array(n + 1).fill(false);
  reachable[0] = true;
  for (let i = 0; i < n; i += 1) {
    if (!reachable[i]) continue;
    const rest = text.slice(i);
    const valMatch = VALUE_OR_SEPARATOR.exec(rest);
    if (valMatch) {
      reachable[i + valMatch[0].length] = true;
    }
    for (const segment of swiftSegments) {
      if (!rest.startsWith(segment)) continue;
      if (UNIT_ONLY_SEGMENT.test(segment)) {
        const before = text.slice(0, i);
        if (!/(?:\d| \/ )$/u.test(before)) continue;
      }
      reachable[i + segment.length] = true;
    }
  }
  return reachable[n];
}

function findMissingPreviewStrings(html, swiftSegments) {
  return extractVisibleJapaneseStrings(html).filter(
    (text) => !isDerivedFromSwift(text, swiftSegments),
  );
}

test('every visible Japanese string in preview HTML appears in the Swift source', () => {
  const swiftSegments = extractSwiftLiteralSegments(readLedgerSwiftSources());
  const pages = readPreviewHtmlPages();
  for (const screen of ['home.html', 'sale-entry.html', 'year-report.html', 'paywall.html']) {
    assert.ok(screen in pages, `Missing preview page ${screen}`);
  }
  for (const [name, html] of Object.entries(pages)) {
    const missing = findMissingPreviewStrings(html, swiftSegments);
    assert.deepEqual(missing, [], `${name} has strings missing from Swift source: ${missing.join(', ')}`);
  }
});

test('preview string check fails on a fixture with a Japanese string missing from Swift', () => {
  const swiftSegments = extractSwiftLiteralSegments(readLedgerSwiftSources());
  const fixture = readPreviewHtmlPages()['home.html'].replace(
    '<span>売れた</span>',
    '<span>未定義の架空ボタン</span>',
  ).replace(
    '<span class="row-headline accent">売れた</span>',
    '<span class="row-headline accent">未定義の架空ボタン</span>',
  );
  const missing = findMissingPreviewStrings(fixture, swiftSegments);
  assert.ok(missing.includes('未定義の架空ボタン'), 'Expected fixture missing string to fail check');
});

test('docs/preview/README.md marks previews as 推測 approximations and gives the regenerate command', () => {
  const readme = readPreviewReadme();
  assert.match(readme, /推測/u);
  assert.match(readme, /node tools\/preview\/render\.mjs/u);
});
