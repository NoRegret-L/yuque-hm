import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { Script, runInNewContext } from 'node:vm';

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

function extractTemplateScript(source, exportName, filename) {
  const declaration = `export const ${exportName}: string = \``;
  const declarationStart = source.indexOf(declaration);
  if (declarationStart < 0) {
    requireCondition(false, `${filename} JavaScript template must be extractable`);
    return null;
  }

  const contentStart = declarationStart + declaration.length;
  const contentEnd = source.indexOf('\`; ', contentStart);
  const terminator = contentEnd >= 0 ? contentEnd : source.indexOf('\`;\n', contentStart);
  if (terminator < 0) {
    requireCondition(false, `${filename} JavaScript template terminator must be present`);
    return null;
  }

  const script = source.slice(contentStart, terminator);
  try {
    new Script(script, { filename });
    return script;
  } catch (error) {
    requireCondition(false, `${filename} JavaScript syntax invalid: ${error.message}`);
    return null;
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
  inspector.includes('schemaVersion: 2') &&
    inspector.includes('landmarks') &&
    inspector.includes('appTree') &&
    inspector.includes('buildFocusedTree') &&
    inspector.includes('data-testid'),
  'DOM inspector must provide the bounded, focused schema-v2 tree'
);

const inspectorScript = extractTemplateScript(
  inspector,
  'YUQUE_DOM_INSPECTION_SCRIPT',
  'YuqueDomInspection.js'
);

for (const forbidden of [
  'document.cookie',
  'localStorage',
  'sessionStorage',
  'indexedDB',
  'textContent',
  'innerText',
  'innerHTML',
  'outerHTML',
  'window.location.href'
]) {
  requireCondition(!inspector.includes(forbidden), `DOM inspector must not read ${forbidden}`);
}

const adapterPath = 'entry/src/main/ets/web/YuqueHomeAdapter.ets';
const adapter = readFileSync(resolve(root, adapterPath), 'utf8');
const menuScript = extractTemplateScript(
  adapter,
  'YUQUE_HOME_MENU_SCRIPT',
  'YuqueHomeMenu.js'
);
const styleScript = extractTemplateScript(
  adapter,
  'YUQUE_HOME_STYLE_SCRIPT',
  'YuqueHomeStyle.js'
);

requireCondition(
  adapter.includes("hostname !== 'www.yuque.com'") &&
    adapter.includes("hostname !== 'yuque.com'") &&
    adapter.includes("window.location.protocol !== 'https:'"),
  'home adapter must be restricted to HTTPS Yuque origins'
);
requireCondition(
  adapter.includes('visibility: hidden !important') &&
    adapter.includes('pointer-events: none !important') &&
    adapter.includes('document.createTextNode(css)'),
  'home adapter must hide only the observed web menu while retaining the DOM click target'
);
requireCondition(
  adapter.includes('#ReactApp .m-wrapper > #header.m-header .navi-left > .btn-burger') &&
    adapter.includes('target.click()'),
  'home adapter must reuse the observed Yuque menu control'
);

for (const forbidden of [
  'document.cookie',
  'localStorage',
  'sessionStorage',
  'indexedDB',
  'textContent',
  'innerText',
  'innerHTML',
  'outerHTML',
  'window.location.href'
]) {
  requireCondition(!adapter.includes(forbidden), `home adapter must not read ${forbidden}`);
}

if (styleScript) {
  class FakeStyleElement {
    id = '';
    children: Array<Object> = [];

    appendChild(node: Object): void {
      this.children.push(node);
    }
  }

  class FakeHead {
    children: Array<FakeStyleElement> = [];

    appendChild(node: FakeStyleElement): void {
      this.children.push(node);
    }
  }

  const head = new FakeHead();
  const fakeDocument = {
    head,
    getElementById: () => null,
    createElement: (tag: string) => new FakeStyleElement(),
    createTextNode: (value: string) => ({ value })
  };
  const trustedStyleContext = {
    window: {
      location: { protocol: 'https:', hostname: 'www.yuque.com' }
    },
    document: fakeDocument
  };

  try {
    const result = runInNewContext(styleScript, trustedStyleContext);
    const style = head.children[0];
    const cssText = String(style?.children[0]?.value || '');
    requireCondition(
      result === 'style-installed' &&
        style?.id === 'yuque-hm-native-menu-style-v1' &&
        cssText.includes('.btn-burger') &&
        cssText.includes('visibility: hidden') &&
        cssText.includes('pointer-events: none'),
      'home stylesheet must hide only the observed web menu control'
    );
  } catch (error) {
    requireCondition(false, 'home stylesheet smoke test failed: ' + error.message);
  }

  const blockedHead = new FakeHead();
  try {
    const result = runInNewContext(styleScript, {
      window: {
        location: { protocol: 'https:', hostname: 'example.com' }
      },
      document: {
        head: blockedHead,
        getElementById: () => null,
        createElement: () => new FakeStyleElement(),
        createTextNode: (value: string) => ({ value })
      }
    });
    requireCondition(
      result === 'unsupported-origin' && blockedHead.children.length === 0,
      'home stylesheet must not modify non-Yuque origins'
    );
  } catch (error) {
    requireCondition(false, 'home stylesheet origin-guard test failed: ' + error.message);
  }
}

if (menuScript) {
  class FakeHTMLElement {
    clicked = false;

    isConnected = true;

    getBoundingClientRect() {
      return { width: 120, height: 52 };
    }

    click() {
      this.clicked = true;
    }
  }

  const selector = '#ReactApp .m-wrapper > #header.m-header .navi-left > .btn-burger';
  const target = new FakeHTMLElement();
  const trustedContext = {
    window: {
      location: { protocol: 'https:', hostname: 'www.yuque.com' },
      getComputedStyle: () => ({ display: 'block', visibility: 'hidden' })
    },
    document: {
      querySelectorAll: (value) => value === selector ? [target] : []
    },
    HTMLElement: FakeHTMLElement
  };

  try {
    const result = JSON.parse(runInNewContext(menuScript, trustedContext));
    requireCondition(
      result.ok === true && target.clicked,
      'home adapter must dispatch click on the unique CSS-hidden Yuque menu'
    );
  } catch (error) {
    requireCondition(false, 'home adapter smoke test failed: ' + error.message);
  }

  const blockedTarget = new FakeHTMLElement();
  const untrustedContext = {
    window: {
      location: { protocol: 'https:', hostname: 'example.com' },
      getComputedStyle: () => ({ display: 'block', visibility: 'visible' })
    },
    document: {
      querySelectorAll: () => [blockedTarget]
    },
    HTMLElement: FakeHTMLElement
  };

  try {
    const result = JSON.parse(runInNewContext(menuScript, untrustedContext));
    requireCondition(
      result.ok === false &&
        result.reason === 'unsupported-origin' &&
        !blockedTarget.clicked,
      'home adapter must not interact with non-Yuque origins'
    );
  } catch (error) {
    requireCondition(false, 'home adapter origin-guard test failed: ' + error.message);
  }
}

if (process.exitCode) {
  process.exit(process.exitCode);
}

console.log('[config-check] HarmonyOS 7 project, DOM inspector and Yuque menu adapter are valid.');
