import { registerHooks } from 'node:module';

// Checks can use fixtures and the fixed repository inputs listed here.
const checks = new URL('../../checks/', import.meta.url).href;
const repositoryInputs = new Map([
  [new URL('screenshot-demo.test.mjs', checks).href, ['../test/helpers/screenshot-sources.mjs']],
  [new URL('preview.test.mjs', checks).href, ['../test/helpers/screenshot-sources.mjs']],
  [new URL('app-store.test.mjs', checks).href, [
    '../docs/app-store/metadata.ja.json',
    '../test/helpers/icon-sources.mjs',
  ]],
  [new URL('publication-allowlist.test.mjs', checks).href, ['../test/helpers/publication-sources.mjs']],
  [new URL('screenshots-workflow.test.mjs', checks).href, ['../test/helpers/workflow-sources.mjs']],
]);
const builtins = new Set(['node:test', 'node:assert/strict']);
registerHooks({
  resolve(specifier, context, nextResolve) {
    if (!context.parentURL?.startsWith(checks) || builtins.has(specifier)) {
      return nextResolve(specifier, context);
    }
    if (repositoryInputs.get(context.parentURL)?.includes(specifier)) {
      return nextResolve(specifier, context);
    }
    if ((specifier.startsWith('./') || specifier.startsWith('../'))
        && new URL(specifier, context.parentURL).href.startsWith(checks)) {
      return nextResolve(specifier, context);
    }
    throw new Error(`Ledger checks cannot import ${specifier}`);
  },
});
