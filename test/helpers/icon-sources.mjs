import { readFileSync } from 'node:fs';

export function readIconCandidates() {
  return Object.fromEntries(['a', 'b', 'c'].map((candidate) => {
    const file = new URL(`../../docs/icon/candidates/${candidate}.svg`, import.meta.url);
    return [candidate, readFileSync(file, 'utf8')];
  }));
}
