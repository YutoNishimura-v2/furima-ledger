import { readdirSync, readFileSync } from 'node:fs';

const sources = new URL('../../Sources/', import.meta.url);

export function readScreenshotSources() {
  return {
    domain: readFileSync(new URL('../../Sources/LedgerDomain/Ledger.swift', import.meta.url), 'utf8'),
    demo: readFileSync(new URL('../../Sources/FurimaLedger/ScreenshotDemo.swift', import.meta.url), 'utf8'),
  };
}

export function readLedgerSwiftSources() {
  return Object.fromEntries(readdirSync(sources, { recursive: true })
    .filter((entry) => entry.endsWith('.swift'))
    .map((entry) => {
      const path = entry.replaceAll('\\', '/');
      return [path, readFileSync(new URL(path, sources), 'utf8')];
    }));
}

export function readBenchmarkDoc() {
  return readFileSync(new URL('../../docs/benchmark.md', import.meta.url), 'utf8');
}

export function readAppStoreDescription() {
  return readFileSync(new URL('../../docs/app-store/description.ja.md', import.meta.url), 'utf8');
}

export function readAppStoreReviewNotes() {
  return readFileSync(new URL('../../docs/app-store/review-notes.ja.md', import.meta.url), 'utf8');
}

export function readLocalStoreKitCatalog() {
  return readFileSync(new URL('../../Subscriptions.storekit', import.meta.url), 'utf8');
}

export function readPreviewHtmlPages() {
  const previewDir = new URL('../../tools/preview/', import.meta.url);
  return Object.fromEntries(readdirSync(previewDir)
    .filter((entry) => entry.endsWith('.html'))
    .sort()
    .map((entry) => [entry, readFileSync(new URL(entry, previewDir), 'utf8')]));
}

export function readPreviewReadme() {
  return readFileSync(new URL('../../docs/preview/README.md', import.meta.url), 'utf8');
}

export function readPreviewStyles() {
  return readFileSync(new URL('../../tools/preview/preview.css', import.meta.url), 'utf8');
}

export function readAppStoreScreenshotInputs() {
  return {
    metadata: JSON.parse(readFileSync(new URL('../../docs/app-store/metadata.ja.json', import.meta.url), 'utf8')),
    copy: readFileSync(new URL('../../docs/app-store/screenshots.ja.md', import.meta.url), 'utf8'),
    uiTests: readFileSync(new URL('../../UITests/ScreenshotTests.swift', import.meta.url), 'utf8'),
  };
}
