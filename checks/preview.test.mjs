import assert from 'node:assert/strict';
import test from 'node:test';
import {
  readLedgerSwiftSources,
  readPreviewHtmlPages,
  readPreviewReadme,
  readPreviewStyles,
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

function relativeLuminance(channels) {
  const linear = channels.map(channel => channel <= 0.04045
    ? channel / 12.92
    : ((channel + 0.055) / 1.055) ** 2.4);
  return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2];
}

function contrastRatio(fill, background, opacity = 1) {
  const channels = hex => hex.match(/[0-9a-f]{2}/gi).map(value => parseInt(value, 16) / 255);
  const surface = channels(background);
  const rendered = channels(fill).map((channel, index) => channel * opacity + surface[index] * (1 - opacity));
  const ratios = [relativeLuminance(surface), relativeLuminance(rendered)];
  return (Math.max(...ratios) + 0.05) / (Math.min(...ratios) + 0.05);
}

test('all monthly bars remain legible when a month is selected', () => {
  const swift = readLedgerSwiftSources()['FurimaLedger/YearView.swift'];
  const marks = swift.match(/BarMark\([^\n]+\)\s*\.foregroundStyle\(Color\.accentColor(?:\.opacity\(([^)]+)\))?\)/u);
  assert.ok(marks, 'Expected the profit series to use the system accent');
  const opacity = Number(marks[1]?.split(':').at(-1) ?? 1);
  const css = readPreviewStyles();
  const lightSurface = css.match(/--bg-card:\s*(#[\da-f]{6})/iu)[1];
  const bars = [...readPreviewHtmlPages()['year-report.html'].matchAll(/<rect\b[^>]+>/gu)];
  assert.equal(bars.length, 12);
  const lightBar = bars[0][0].match(/\bfill="(#[\da-f]{6})"/iu)[1];
  for (const [fill, surface] of [[lightBar, lightSurface], ['#0a84ff', '#1c1c1e']]) {
    assert.ok(contrastRatio(fill, surface, opacity) >= 3, 'Unselected Swift bars must reach 3:1');
  }
  for (const [bar] of bars) {
    const fill = bar.match(/\bfill="(#[\da-f]{6})"/iu)[1];
    const alpha = Number(bar.match(/fill-opacity="([\d.]+)"/u)?.[1] ?? 1);
    assert.ok(contrastRatio(fill, lightSurface, alpha) >= 3, 'Preview bars must reach 3:1');
  }
  assert.match(swift, /RuleMark\(x: \.value\("月", Double\(month\)\)\)[\s\S]+?\.lineStyle\(StrokeStyle\([^\n]*dash:/u);
});

test('annual preview disclosure shows the screenshot fixture totals and its archived PNG is labeled', () => {
  const html = readPreviewHtmlPages()['year-report.html'];
  const disclosure = html.match(/<details[^>]*>\s*<summary>年間集計の内訳<\/summary>([\s\S]*?)<\/details>/u);
  assert.ok(disclosure, 'Annual totals must start collapsed');
  // ScreenshotDemo's 22 completed sales as of November 2026.
  for (const [label, amount] of [
    ['売上', '¥121,770'], ['利益率', '58.2%'], ['件数', '22件'], ['総費用', '¥50,919'],
    ['手数料', '¥10,219'], ['送料', '¥4,620'], ['仕入れ値', '¥36,080'], ['梱包費', '¥0'],
  ]) {
    assert.ok(disclosure[1].includes(`<span>${label}</span><span class="mono">${amount}</span>`),
      `Missing ${label} ${amount} inside annual details`);
  }
  assert.match(readPreviewReadme(), /`year-report-390\.png`[^\r\n]*旧版[^\r\n]*`tools\/preview\/year-report\.html`/u);
});

test('the annual preview export link reaches its section and labels share bar centers', () => {
  const html = readPreviewHtmlPages()['year-report.html'];
  const target = html.match(/<a[^>]+href="#([^"]+)"[^>]*>[\s\S]*?書き出し欄へ移動[\s\S]*?<\/a>/u);
  assert.ok(target && html.includes(`<h2 class="section-header" id="${target[1]}">書き出し</h2>`));
  const axis = html.match(/class="chart-axis-labels" style="width: (\d+)px;">([\s\S]*?)<\/div>/u);
  assert.ok(axis);
  const plotWidth = Number(axis[1]);
  const labels = [...axis[2].matchAll(/<span>([^<]*)<\/span>/gu)].map(([, label]) => label);
  const bars = [...html.matchAll(/<rect x="([\d.]+)" y="[\d.]+" width="([\d.]+)"/gu)];
  assert.equal(bars.length, 12);
  assert.equal(labels.length, bars.length);
  bars.forEach(([, x, width], index) => {
    assert.equal(labels[index], index % 2 === 0 ? `${index + 1}月` : '');
    assert.equal(Number(x) + Number(width) / 2, (index + 0.5) * plotWidth / bars.length);
  });
});

test('home status filter is one menu row, never a clipped chip row at 390px', () => {
  const home = readPreviewHtmlPages()['home.html'];
  assert.doesNotMatch(home, /overflow-x\s*:\s*(?:auto|scroll)/u, 'chips must not scroll off the right edge');
  assert.doesNotMatch(home, /<button\b[^>]*>[^<]*件<\/button>/u, 'no per-status chip buttons');
  assert.match(home, /class="row status-filter"[\s\S]*?<span class="status-filter-label">すべて 18件<\/span>/u);
  const swift = readLedgerSwiftSources()['FurimaLedger/HomeView.swift'];
  assert.match(swift, /private func statusFilters[\s\S]*?Menu \{\s*Picker\("商品の状態"/u);
  assert.doesNotMatch(swift, /ScrollView\(\.horizontal/u);
});
