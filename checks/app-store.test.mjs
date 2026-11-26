import assert from 'node:assert/strict';
import test from 'node:test';
import metadata from '../docs/app-store/metadata.ja.json' with { type: 'json' };
import { readIconCandidates } from '../test/helpers/icon-sources.mjs';

function checkLength(value, field, maximum) {
  assert.equal(typeof value, 'string', `${field} must be a string`);
  const length = Array.from(value).length;
  assert.ok(length > 0 && length <= maximum, `${field} must be 1–${maximum} characters (got ${length})`);
}

test('Japanese App Store subtitle fits 30 characters', () => {
  checkLength(metadata.subtitle, 'subtitle', 30);
});

test('Japanese App Store keywords fit 100 characters', () => {
  checkLength(metadata.searchTerms, 'searchTerms', 100);
});

test('metadata length check rejects the first character over each limit', () => {
  for (const [field, limit] of [['subtitle', 30], ['searchTerms', 100]]) {
    checkLength('売'.repeat(limit), field, limit);
    assert.throws(() => checkLength('売'.repeat(limit + 1), field, limit), {
      code: 'ERR_ASSERTION',
      message: new RegExp(`^${field} must be 1–${limit} characters`),
    });
  }
});

const allowedAttributes = {
  rect: ['x', 'y', 'width', 'height', 'fill'],
  circle: ['cx', 'cy', 'r', 'fill'],
  path: ['d', 'fill'],
  text: ['x', 'y', 'font-size', 'fill'],
};

function parseAttributes(source, allowed) {
  const attributes = new Map();
  const attribute = /[ \t\r\n]+([A-Za-z][\w-]*)="([^"<&]*)"/y;
  let position = 0;
  while (position < source.length) {
    const match = attribute.exec(source);
    assert.ok(match, 'Malformed SVG attribute');
    const [, name, value] = match;
    assert.ok(allowed.includes(name), `Unsupported SVG attribute: ${name}`);
    assert.ok(!attributes.has(name), `Duplicate SVG attribute: ${name}`);
    attributes.set(name, value);
    position = attribute.lastIndex;
  }
  return attributes;
}

function trimXmlWhitespace(source) {
  return source.replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, '');
}

function checkIcon(source) {
  // Parse the flat SVG subset used by the icon artwork. Other elements and
  // attributes (including images, styles, and links) are invalid in this subset.
  assert.ok(!/[^\u0009\u000a\u000d\u0020-\ud7ff\ue000-\ufffd\u{10000}-\u{10ffff}]/u.test(source),
    'Invalid XML character');
  const root = /^<svg([^<>]*)>([\s\S]*)<\/svg>$/.exec(trimXmlWhitespace(source));
  assert.ok(root, 'Expected a single SVG root');
  const [, rootAttributes, content] = root;
  const svg = parseAttributes(rootAttributes, ['xmlns', 'width', 'height', 'viewBox']);
  assert.equal(svg.get('xmlns'), 'http://www.w3.org/2000/svg');
  assert.equal(svg.get('width'), '1024');
  assert.equal(svg.get('height'), '1024');
  assert.equal(svg.get('viewBox'), '0 0 1024 1024');

  const element = /[ \t\r\n]*(?:<(rect|circle|path)([^<>]*?)\/>|<(text)([^<>]*)>([^<&]*)<\/text>)/y;
  const artwork = trimXmlWhitespace(content);
  const colors = new Set();
  let position = 0;
  while (position < artwork.length) {
    const match = element.exec(artwork);
    assert.ok(match, 'Malformed or unsupported SVG element');
    const [, shape, shapeAttributes, textTag, textAttributes, glyph] = match;
    const tag = shape ?? textTag;
    const attributes = parseAttributes(shapeAttributes ?? textAttributes, allowedAttributes[tag]);
    if (tag === 'text') {
      assert.ok([...glyph].length <= 1, 'SVG text must contain at most one glyph');
    }
    const fill = attributes.get('fill');
    assert.match(fill ?? '', /^#[0-9a-f]{6}$/i, 'Use an opaque flat fill');
    colors.add(fill.toLowerCase());
    if (position === 0) {
      assert.equal(tag, 'rect', 'Start with an opaque square background');
      assert.equal(attributes.get('x') ?? '0', '0');
      assert.equal(attributes.get('y') ?? '0', '0');
      assert.equal(attributes.get('width'), '1024');
      assert.equal(attributes.get('height'), '1024');
    }
    position = element.lastIndex;
  }
  assert.ok(colors.size >= 2 && colors.size <= 3, 'Use two or three colors');
}

const candidates = readIconCandidates();
for (const [candidate, source] of Object.entries(candidates)) {
  test(`App Store icon candidate ${candidate} is an opaque 1024px vector`, () => {
    checkIcon(source);
  });
}

test('icon check rejects malformed XML, a wrong viewBox, long text, references and images', () => {
  const source = candidates.a;
  assert.throws(() => checkIcon(source.replace('</svg>', '</path>')), /single SVG root/);
  assert.throws(() => checkIcon(source.replace('0 0 1024 1024', '0 0 512 512')), /0 0 1024 1024/);
  assert.doesNotThrow(() => checkIcon(source.replace('</svg>', '<text fill="#522E23">¥</text></svg>')));
  assert.throws(() => checkIcon(source.replace('</svg>', '<text fill="#522E23">利益</text></svg>')), /one glyph/);
  assert.throws(() => checkIcon(source.replace('<path ', '<path href="https://example.invalid" ')), /SVG attribute: href/);
  assert.throws(() => checkIcon(source.replace('</svg>', '<image href="data:image/png;base64,AA=="/></svg>')), /unsupported SVG element/);
});
