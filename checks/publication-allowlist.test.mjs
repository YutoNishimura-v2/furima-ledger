import assert from 'node:assert/strict';
import test from 'node:test';
import { readPublicationSources } from '../test/helpers/publication-sources.mjs';

test('publication allowlist contains only SHA-256 fingerprints with review rows', () => {
  const { recipe, review } = readPublicationSources();
  const allow = recipe.publish?.allow;
  assert.ok(Array.isArray(allow), 'land.json publish.allow must be an array');

  const section = review.split(/^#{1,2} /mu)
    .find((part) => /^Publication allowlist\r?\n/u.test(part));
  assert.ok(section, 'docs/publish-review.md must have a Publication allowlist section');

  const fingerprints = new Set(Array.from(
    section.matchAll(/^\|\s*`([0-9a-f]{64})`\s*\|/gmu),
    ([, fingerprint]) => fingerprint,
  ));
  for (const fingerprint of allow) {
    assert.ok(typeof fingerprint === 'string' && /^[0-9a-f]{64}$/u.test(fingerprint),
      'Each publish.allow entry must be 64 lowercase hex characters');
    assert.ok(fingerprints.has(fingerprint), `Missing publication review row for ${fingerprint}`);
  }
});
