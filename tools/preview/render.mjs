import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, statSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const scriptDir = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(scriptDir, '../..');
const outDir = join(repoRoot, 'docs/preview');
const tmpRoot = join(repoRoot, 'tmp');

const screens = [
  ['home.html', 'home-390.png'],
  ['sale-entry.html', 'sale-entry-390.png'],
  ['year-report.html', 'year-report-390.png'],
  ['paywall.html', 'paywall-390.png'],
];

const requestedPage = process.argv[2];
const selectedScreens = requestedPage
  ? screens.filter(([htmlName]) => htmlName === requestedPage)
  : screens;
if (selectedScreens.length === 0) {
  throw new Error(`Unknown preview page: ${requestedPage}`);
}

function findBrowser() {
  const candidates = [
    process.env.PREVIEW_BROWSER,
    'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe',
    'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe',
    process.env.LOCALAPPDATA && join(process.env.LOCALAPPDATA, 'Google\\Chrome\\Application\\chrome.exe'),
    'C:\\Program Files\\Microsoft\\Edge\\Application\\msedge.exe',
    'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe',
  ].filter(Boolean);

  for (const candidate of candidates) {
    if (existsSync(candidate)) return candidate;
  }
  throw new Error('No local Chromium browser (Chrome or Edge) found on this PC.');
}

const browser = findBrowser();
mkdirSync(outDir, { recursive: true });
mkdirSync(tmpRoot, { recursive: true });
const userDataDir = mkdtempSync(join(tmpRoot, 'preview-chrome-'));

try {
  for (const [htmlName, pngName] of selectedScreens) {
    const htmlPath = join(scriptDir, htmlName);
    const pngPath = join(outDir, pngName);
    const url = pathToFileURL(htmlPath).href;
    execFileSync(
      browser,
      [
        '--headless=new',
        '--disable-gpu',
        '--no-first-run',
        '--no-default-browser-check',
        '--disable-background-networking',
        '--hide-scrollbars',
        '--force-device-scale-factor=1',
        '--window-size=390,844',
        `--user-data-dir=${userDataDir}`,
        `--screenshot=${pngPath}`,
        url,
      ],
      { stdio: 'pipe', windowsHide: true },
    );
    const bytes = readFileSync(pngPath);
    const size = statSync(pngPath).size;
    const sha256 = createHash('sha256').update(bytes).digest('hex');
    console.log(`${pngName}: ${size} bytes, sha256=${sha256}`);
  }
} finally {
  rmSync(userDataDir, { recursive: true, force: true });
}
