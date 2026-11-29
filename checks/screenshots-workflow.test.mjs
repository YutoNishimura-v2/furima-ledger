import assert from 'node:assert/strict';
import test from 'node:test';
import { readLineEndingState, readScreenshotsWorkflow } from '../test/helpers/workflow-sources.mjs';

function parseBlockScalar(lines, startIndex, parentIndent) {
  let blockIndent = null;
  const collected = [];
  let index = startIndex;

  while (index < lines.length) {
    const line = lines[index];
    if (line.trim() === '') {
      collected.push('');
      index += 1;
      continue;
    }
    const indent = line.search(/\S/u);
    if (indent <= parentIndent) break;
    if (blockIndent === null) blockIndent = indent;
    collected.push(line.slice(Math.min(blockIndent, indent)));
    index += 1;
  }

  while (collected.length > 0 && collected[collected.length - 1] === '') {
    collected.pop();
  }
  return { value: collected.join('\n'), nextIndex: index };
}

function parseMapping(lines, startIndex, minIndent) {
  const result = {};
  let index = startIndex;

  while (index < lines.length) {
    const line = lines[index];
    if (line.trim() === '' || line.trim().startsWith('#')) {
      index += 1;
      continue;
    }
    const indent = line.search(/\S/u);
    if (indent < minIndent) break;
    const match = /^(\s*)([A-Za-z0-9_-]+):\s*(.*)$/u.exec(line);
    if (!match) {
      index += 1;
      continue;
    }
    const [, , key, rawValue] = match;
    result[key] = rawValue.trim();
    index += 1;
  }
  return { value: result, nextIndex: index };
}

function parsePushPaths(yamlText) {
  const lines = yamlText.replaceAll('\r\n', '\n').split('\n');
  const pathsIndex = lines.findIndex((line) => /^\s+paths:\s*$/u.test(line));
  assert.ok(pathsIndex >= 0, 'Expected push paths list in workflow');
  const baseIndent = lines[pathsIndex].search(/\S/u);
  const paths = [];
  for (let i = pathsIndex + 1; i < lines.length; i += 1) {
    const line = lines[i];
    if (line.trim() === '') continue;
    const indent = line.search(/\S/u);
    if (indent <= baseIndent) break;
    const item = /^\s*-\s+(.+)$/u.exec(line);
    if (item) {
      paths.push(item[1].trim().replace(/^['"]|['"]$/gu, ''));
    }
  }
  return paths;
}

function parseWorkflowSteps(yamlText) {
  const lines = yamlText.replaceAll('\r\n', '\n').split('\n');
  const stepsHeaderIndex = lines.findIndex((line) => /^\s+steps:\s*$/u.test(line));
  assert.ok(stepsHeaderIndex >= 0, 'Expected steps: section in workflow');
  const stepsIndent = lines[stepsHeaderIndex].search(/\S/u);

  const steps = [];
  let current = null;
  let itemIndent = null;
  let keyIndent = null;
  let i = stepsHeaderIndex + 1;

  while (i < lines.length) {
    const line = lines[i];
    if (line.trim() === '' || line.trim().startsWith('#')) {
      i += 1;
      continue;
    }
    const indent = line.search(/\S/u);
    if (indent <= stepsIndent) break;

    const itemMatch = /^(\s*)-\s+([A-Za-z0-9_-]+):\s*(.*)$/u.exec(line);
    if (itemMatch && (itemIndent === null || itemMatch[1].length === itemIndent)) {
      itemIndent = itemMatch[1].length;
      keyIndent = itemIndent + 2;
      current = {};
      steps.push(current);
      const key = itemMatch[2];
      const rawValue = itemMatch[3].trim();
      if (rawValue === '|' || rawValue === '|-') {
        const parsed = parseBlockScalar(lines, i + 1, itemIndent);
        current[key] = parsed.value;
        i = parsed.nextIndex;
        continue;
      }
      current[key] = rawValue;
      i += 1;
      continue;
    }

    assert.ok(current, 'Unexpected line before first step');
    const propMatch = /^(\s*)([A-Za-z0-9_-]+):\s*(.*)$/u.exec(line);
    if (!propMatch || propMatch[1].length !== keyIndent) {
      i += 1;
      continue;
    }
    const key = propMatch[2];
    const rawValue = propMatch[3].trim();
    if (rawValue === '|' || rawValue === '|-') {
      const parsed = parseBlockScalar(lines, i + 1, keyIndent);
      current[key] = parsed.value;
      i = parsed.nextIndex;
      continue;
    }
    if (rawValue === '') {
      const nested = parseMapping(lines, i + 1, keyIndent + 1);
      current[key] = nested.value;
      i = nested.nextIndex;
      continue;
    }
    current[key] = rawValue;
    i += 1;
  }

  return steps;
}

const { workflow, publishScript, uiTests } = readScreenshotsWorkflow();
const steps = parseWorkflowSteps(workflow);

test('every run step before failure handling tees output under tmp/ci-logs/ with pipefail', () => {
  const paths = parsePushPaths(workflow);
  assert.ok(paths.includes('.github/workflows/screenshots.yml'));
  assert.ok(paths.includes('.github/scripts/**'));

  const failureStep = steps[steps.length - 1];
  assert.equal(failureStep.if, 'failure()');

  const preFailureRunSteps = steps.slice(0, -1).filter((step) => typeof step.run === 'string');
  assert.equal(preFailureRunSteps.length, 4);

  const logFiles = new Set();
  for (const step of preFailureRunSteps) {
    assert.match(step.run, /set -e?o pipefail/u, `${step.name} must enable pipefail`);
    const logMatch = step.run.match(/tmp\/ci-logs\/([0-9]+-[a-z0-9-]+\.log)/u);
    assert.ok(logMatch, `${step.name} must record output under tmp/ci-logs/`);
    assert.ok(!logFiles.has(logMatch[1]), `Duplicate log file ${logMatch[1]}`);
    logFiles.add(logMatch[1]);
  }

  const buildStep = steps.find((step) => step.name === 'Build and capture screenshots');
  assert.ok(buildStep, 'Expected build step');
  assert.match(buildStep.run, /set -e?o pipefail/u);
  assert.match(buildStep.run, /xcodebuild[\s\S]+\| tee tmp\/ci-logs\/02-build\.log tmp\/xcodebuild-screenshots\.log/u);
});

test('simulator setup keeps the battery status bar override using a supported state', () => {
  const simulatorStep = steps.find((step) => step.id === 'simulator');
  assert.ok(simulatorStep, 'Expected simulator setup step');
  const run = simulatorStep.run.replaceAll(/\\\n\s*/gu, ' ');
  const override = run.split('\n').find((line) => line.includes('simctl status_bar'));
  assert.match(override ?? '', /\bstatus_bar\s+"\$udid"\s+override\b.*--batteryState discharging\s+--batteryLevel 100\b/u);
});

test('success preparation writes index.md starting with 成功 and commit SHA and keeps every screen', () => {
  const prepareStep = steps.find((step) => step.name === 'Prepare the screenshot branch');
  assert.ok(prepareStep, 'Expected Prepare the screenshot branch step');
  assert.match(prepareStep.run, /f"成功 \{sha\}"/u);
  assert.match(prepareStep.run, /os\.environ\["GITHUB_SHA"\]/u);
  assert.match(prepareStep.run, /\(output \/ "index\.md"\)\.write_text/u);
  for (const title of ['ホーム', '商品を追加', '売却を記録', '長期在庫', '年間集計', 'プロプラン']) {
    assert.ok(prepareStep.run.includes(`"${title}"`), `Missing screen title ${title}`);
  }
});

test('final failure step publishes ci-shots index.md, error lines, 150-line tails, and .txt logs', () => {
  const failureStep = steps[steps.length - 1];
  assert.equal(failureStep.if, 'failure()');
  assert.equal(failureStep.env?.GITHUB_TOKEN, '${{ secrets.GITHUB_TOKEN }}');
  for (const key of ['SIMULATOR_OUTCOME', 'BUILD_OUTCOME', 'PREPARE_OUTCOME', 'PUBLISH_OUTCOME']) {
    assert.match(failureStep.env?.[key] ?? '', /\$\{\{\s*steps\.\w+\.outcome\s*\}\}/u);
  }

  const script = failureStep.run;
  assert.match(script, /f"失敗 \{sha\}"/u);
  assert.match(script, /GITHUB_SERVER_URL/u);
  assert.match(script, /GITHUB_REPOSITORY/u);
  assert.match(script, /GITHUB_RUN_ID/u);
  assert.match(script, /Failed step:/u);
  assert.match(script, /error:/u);
  assert.match(script, /BUILD FAILED/u);
  assert.match(script, /Testing failed/u);
  assert.match(script, /xcodegen/u);
  assert.match(script, /lines\[-150:\]/u);
  assert.match(script, /shutil\.copyfile\(log_path, output \/ txt_name\)/u);
  assert.match(script, /txt_name = f"\{log_path\.stem\}\.txt"/u);
  assert.match(script, /\(output \/ "index\.md"\)\.write_text/u);
});

test('success preparation adds the accessibility captures to the existing light and dark index', () => {
  const prepareStep = steps.find((step) => step.id === 'prepare');
  assert.ok(prepareStep, 'Expected screenshot preparation step');
  const script = prepareStep.run;
  const screens = Array.from(script.matchAll(/^    \("([a-z-]+)", "[^"]+"\),$/gmu), ([, screen]) => screen);
  assert.deepEqual(screens, [
    'home', 'item-entry', 'mark-as-sold', 'inventory-aging',
    'yearly-start', 'yearly-chart', 'yearly-export',
    'paywall', 'paywall-offers', 'paywall-renewal',
  ]);
  assert.match(script, /screenshot_link\(f"light-\{screen\}"/u);
  assert.match(script, /screenshot_link\(f"dark-\{screen\}"/u);
  const accessibilitySection = /index\.extend\(\[([\s\S]*?)\]\)/u.exec(script)?.[1];
  assert.ok(accessibilitySection, 'Expected an additional section in the index');
  const accessibilityCaptures = Array.from(
    accessibilitySection.matchAll(/screenshot_link\("(a11y-[a-z-]+)", "[^"]+"\)/gu),
    ([, name]) => name,
  );
  assert.deepEqual(accessibilityCaptures, [
    'a11y-home', 'a11y-dark-home', 'a11y-mark-as-sold', 'a11y-dark-mark-as-sold',
    'a11y-inventory-aging', 'a11y-dark-inventory-aging',
    'a11y-yearly-start', 'a11y-dark-yearly-start',
    'a11y-yearly-chart', 'a11y-dark-yearly-chart',
    'a11y-yearly-export', 'a11y-dark-yearly-export',
    'a11y-paywall', 'a11y-dark-paywall', 'a11y-paywall-offers', 'a11y-dark-paywall-offers',
    'a11y-paywall-renewal', 'a11y-dark-paywall-renewal',
  ]);
  assert.match(script, /shutil\.copyfile\(matches\[0\], output \/ f"\{name\}\.png"\)/u);
  assert.match(script, /return f"!\[\{label\}\]\(\{name\}\.png\)"/u);
});

test('the yearly report is captured at opening, at the chart and at the export destination in every setting', () => {
  const year = /private func verifyYear[\s\S]*?\n    \}\n/u.exec(uiTests)?.[0] ?? '';
  const order = ['yearly-start', 'yearly-chart', 'yearly-export'].map((name) => year.indexOf(`capture("${name}", theme: theme`));
  assert.ok(order.every((at) => at > 0) && order[0] < order[1] && order[1] < order[2], 'three yearly captures in order');
  assert.match(year, /assertFullyVisible\(exportLink, in: app\)\s+if let theme \{ capture\("yearly-start"/u);
  assert.match(year, /assertFullyVisible\(chart, in: app\)\s+if let theme \{ capture\("yearly-chart"/u);
  assert.match(year, /soldCSV\.label, "2026年の売却済みCSVを書き出す（22件）"\)[^\n]*\n[^\n]*\n\s+if let theme \{ capture\("yearly-export"/u);
  for (const theme of ['"light"', '"dark"', '"a11y"', '"a11y-dark"']) {
    assert.ok(uiTests.includes(`verifyYear(theme: ${theme}`), `Missing yearly capture setting ${theme}`);
  }
});

test('text sources are stored and checked out with LF, so one edit never rewrites a whole file', () => {
  const { gitattributes, files } = readLineEndingState();
  const rules = gitattributes.split(/\r?\n/u)
    .map((line) => line.trim().split(/\s+/u))
    .filter(([pattern]) => pattern && !pattern.startsWith('#'));
  for (const extension of ['swift', 'yml', 'mjs', 'sh']) {
    const forcesLf = rules.some(([pattern, ...attributes]) =>
      (pattern === '*' || pattern === `*.${extension}`) && attributes.includes('eol=lf')
      && (attributes.includes('text') || attributes.includes('text=auto')));
    assert.ok(forcesLf, `.gitattributes must set text eol=lf for *.${extension}`);
  }
  for (const [path, text] of Object.entries(files)) {
    assert.ok(!text.includes('\r'), `${path} must have LF line endings`);
  }
});

test('branch push token and force-push logic exists once in the shared publish script', () => {
  const publishStep = steps.find((step) => step.name === 'Publish the orphan branch');
  const failureStep = steps[steps.length - 1];
  assert.ok(publishStep, 'Expected Publish the orphan branch step');
  assert.match(publishStep.run, /bash \.github\/scripts\/publish-ci-shots\.sh/u);
  assert.match(failureStep.run, /bash \.github\/scripts\/publish-ci-shots\.sh/u);

  assert.doesNotMatch(workflow, /CI_SHOTS_HTTP_HEADER/u);
  assert.doesNotMatch(workflow, /git\b[^\n]*\bpush\b[^\n]*--force/u);

  assert.equal([...publishScript.matchAll(/CI_SHOTS_HTTP_HEADER=/gu)].length, 1);
  assert.equal([...publishScript.matchAll(/--force/gu)].length, 1);
  assert.match(publishScript, /echo "::add-mask::\$auth"/u);
  assert.match(publishScript, /HEAD:refs\/heads\/ci-shots/u);
  assert.doesNotMatch(publishScript, /echo[^\n]*GITHUB_TOKEN/u);
});

test('workflow parser rejects a fixture missing if: failure() or index.md', () => {
  const withoutFailureIf = workflow.replace('        if: failure()\n', '');
  const brokenSteps = parseWorkflowSteps(withoutFailureIf);
  assert.notEqual(brokenSteps[brokenSteps.length - 1].if, 'failure()');

  const withoutIndexWrite = workflow.replaceAll('(output / "index.md").write_text', '(output / "other.md").write_text');
  const brokenWriteSteps = parseWorkflowSteps(withoutIndexWrite);
  assert.doesNotMatch(brokenWriteSteps[brokenWriteSteps.length - 1].run, /index\.md/u);
});

function minutes(text, indent) {
  const match = new RegExp(`^${' '.repeat(indent)}timeout-minutes:\\s*(\\d+)\\s*$`, 'mu').exec(text);
  return match ? Number(match[1]) : null;
}

test('job limit is 45 minutes and the build step times out first so its log is published', () => {
  assert.equal(minutes(workflow, 4), 45, 'job timeout-minutes');
  const build = Number(steps.find((step) => step.id === 'build')['timeout-minutes']);
  assert.ok(build >= 30 && build <= 37, `build step timeout ${build} must leave room for prepare, publish and failure log`);
  assert.ok(45 - build >= 8, 'the job must outlive the build step by the prepare, publish and failure-log time');
  assert.equal(minutes(workflow.replace('timeout-minutes: 45', 'timeout-minutes: 15'), 4), 15);
});

test('the build step limit keeps 40% margin over the estimated passing run', () => {
  // Run #16 (10 of 18 tests failed early) took ui_tests=1323 s and build_for_testing=82 s. A passing run
  // is estimated at 1430 s of UI tests (per-test times of run #16 plus the skipped remainder, with no credit
  // for the faster scrolling and the opening-only second accessibility pass already counted at 55 s).
  const estimatedSeconds = 82 + 1430;
  const build = Number(steps.find((step) => step.id === 'build')['timeout-minutes']);
  assert.ok(build * 60 >= estimatedSeconds * 1.4, `${build} min leaves less than 40% margin over ${estimatedSeconds} s`);
});

test('build and test are timed as separate phases and the durations reach the index', () => {
  const build = steps.find((step) => step.id === 'build').run;
  const sim = steps.find((step) => step.id === 'simulator').run;
  assert.match(build, /xcodebuild build-for-testing[\s\S]*xcodebuild test-without-building/u);
  assert.match(build, /-derivedDataPath tmp\/DerivedData[\s\S]*-derivedDataPath tmp\/DerivedData/u);
  assert.match(build, /-resultBundlePath tmp\/Screenshots\.xcresult/u);
  assert.match(build, /phase=build_for_testing[\s\S]*phase=ui_tests/u);
  assert.match(build, /trap 'echo "\$phase=\$\(\(SECONDS - start\)\)" >> tmp\/step-seconds\.txt' EXIT/u);
  assert.match(sim, /simulator_setup=\$SECONDS/u);
  const prepare = steps.find((step) => step.id === 'prepare').run;
  assert.match(prepare, /tmp\/step-seconds\.txt[\s\S]*所要時間（秒）/u);
  assert.match(steps[steps.length - 1].run, /tmp\/step-seconds\.txt[\s\S]*所要時間（秒）/u);
});
