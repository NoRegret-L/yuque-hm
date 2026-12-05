import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const root = process.cwd();

function readJson(path) {
  return JSON.parse(readFileSync(resolve(root, path), 'utf8'));
}

function requireCondition(condition, message) {
  if (!condition) {
    console.error(`[config-check] FAIL: ${message}`);
    process.exitCode = 1;
  }
}

const project = readJson('build-profile.json5');
const product = project.app.products.find((item) => item.name === 'default');

requireCondition(Boolean(product), 'default build product must exist');
requireCondition(
  Array.isArray(project.app.signingConfigs) && project.app.signingConfigs.length === 0,
  'signingConfigs must remain empty; CI publishes unsigned HAP only'
);

if (product) {
  requireCondition(product.runtimeOS === 'HarmonyOS', 'runtimeOS must be HarmonyOS');
  requireCondition(product.compileSdkVersion === '26.0.0', 'compileSdkVersion must be 26.0.0');
  requireCondition(product.targetSdkVersion === '26.0.0', 'targetSdkVersion must be 26.0.0');
  requireCondition(product.compatibleSdkVersion === '26.0.0', 'compatibleSdkVersion must be 26.0.0');
  requireCondition(
    !Object.hasOwn(product, 'signingConfig'),
    'default product must not reference a signingConfig'
  );
}

const app = readJson('AppScope/app.json5');
requireCondition(app.app.bundleName === 'com.noregret.yuquehm', 'bundleName changed unexpectedly');

const moduleConfig = readJson('entry/src/main/module.json5');
requireCondition(
  moduleConfig.module.requestPermissions.some((permission) => permission.name === 'ohos.permission.INTERNET'),
  'INTERNET permission must be declared'
);
requireCondition(
  moduleConfig.module.abilities.some((ability) => ability.name === 'EntryAbility'),
  'EntryAbility must be declared'
);

const pages = readJson('entry/src/main/resources/base/profile/main_pages.json');
requireCondition(pages.src.includes('pages/Index'), 'pages/Index must be registered');

const inspectorPath = 'entry/src/main/ets/web/YuqueDomInspector.ets';
const inspector = readFileSync(resolve(root, inspectorPath), 'utf8');
requireCondition(
  inspector.includes("hostname !== 'www.yuque.com'") &&
    inspector.includes("hostname !== 'yuque.com'") &&
    inspector.includes("window.location.protocol !== 'https:'"),
  'DOM inspector must be restricted to HTTPS Yuque origins'
);
requireCondition(
  inspector.includes('bodyOutline') &&
    inspector.includes('editorSignals') &&
    inspector.includes('data-testid'),
  'DOM inspector must report structural and editor signals'
);
for (const forbidden of [
  'document.cookie',
  'localStorage',
  'sessionStorage',
  'indexedDB',
  'textContent',
  'innerText'
]) {
  requireCondition(!inspector.includes(forbidden), `DOM inspector must not read ${forbidden}`);
}

if (process.exitCode) {
  process.exit(process.exitCode);
}

console.log('[config-check] HarmonyOS 7 unsigned-HAP project configuration is valid.');
