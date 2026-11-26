import { readFileSync } from 'node:fs';

export function readPublicationSources() {
  return {
    recipe: JSON.parse(readFileSync(new URL('../../land.json', import.meta.url), 'utf8')),
    review: readFileSync(new URL('../../docs/publish-review.md', import.meta.url), 'utf8'),
  };
}
