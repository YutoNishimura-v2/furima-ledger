import { readFileSync } from 'node:fs';

function readRaw(path) {
  return readFileSync(new URL(path, import.meta.url), 'utf8');
}

// Reads a Windows checkout that converted line endings anyway; .gitattributes keeps the repository on LF.
function readLf(path) {
  return readRaw(path).replaceAll('\r\n', '\n');
}

export function readScreenshotsWorkflow() {
  return {
    workflow: readLf('../../.github/workflows/screenshots.yml'),
    publishScript: readLf('../../.github/scripts/publish-ci-shots.sh'),
    uiTests: readLf('../../UITests/ScreenshotTests.swift'),
  };
}

/** The line-ending rules and the bytes of the files that the screenshot run edits every round. */
export function readLineEndingState() {
  return {
    gitattributes: readRaw('../../.gitattributes'),
    files: Object.fromEntries([
      '.github/workflows/screenshots.yml',
      'UITests/ScreenshotTests.swift',
    ].map((path) => [path, readRaw(`../../${path}`)])),
  };
}
