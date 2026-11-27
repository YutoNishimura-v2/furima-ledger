import { readFileSync } from 'node:fs';

export function readScreenshotsWorkflow() {
  return {
    workflow: readFileSync(new URL('../../.github/workflows/screenshots.yml', import.meta.url), 'utf8'),
    publishScript: readFileSync(new URL('../../.github/scripts/publish-ci-shots.sh', import.meta.url), 'utf8'),
  };
}
