export const YUQUE_DOM_INSPECTION_SCRIPT: string = `
(() => {
  const hostname = window.location.hostname.toLowerCase();
  if (window.location.protocol !== 'https:' ||
      (hostname !== 'www.yuque.com' && hostname !== 'yuque.com')) {
    return JSON.stringify({
      ok: false,
      reason: 'unsupported-origin',
      schemaVersion: 1
    });
  }

  const safeToken = (rawValue) => {
    const value = String(rawValue || '');
    if (value.length === 0) {
      return '';
    }
    if (value.length > 80) {
      return '[long]';
    }

    const chars = Array.from(value);
    const numeric = chars.every((char) => char >= '0' && char <= '9');
    const hexLike = value.length >= 16 && chars.every((char) =>
      '0123456789abcdef-'.includes(char.toLowerCase())
    );

    return numeric || hexLike ? '[dynamic]' : value;
  };

  const describeElement = (element) => {
    const rect = element.getBoundingClientRect();
    const style = window.getComputedStyle(element);
    const classes = Array.from(element.classList)
      .slice(0, 8)
      .map((name) => safeToken(name));
    const dataAttributes = {};
    const attributeNames = [
      'data-testid',
      'data-test',
      'data-component',
      'data-role',
      'data-name'
    ];

    attributeNames.forEach((name) => {
      const value = element.getAttribute(name);
      if (value) {
        dataAttributes[name] = safeToken(value);
      }
    });

    return {
      tag: element.tagName.toLowerCase(),
      id: safeToken(element.id),
      classes,
      role: safeToken(element.getAttribute('role')),
      dataAttributes,
      hasAriaLabel: element.hasAttribute('aria-label'),
      childCount: element.children.length,
      editable: element.isContentEditable,
      visible: rect.width > 0 && rect.height > 0 &&
        style.display !== 'none' && style.visibility !== 'hidden',
      size: {
        width: Math.round(rect.width),
        height: Math.round(rect.height)
      }
    };
  };

  const outlineBudget = { remaining: 72 };
  const buildOutline = (element, depth) => {
    if (!element || depth <= 0 || outlineBudget.remaining <= 0) {
      return [];
    }

    const output = [];
    const children = Array.from(element.children).slice(0, 10);
    children.forEach((child) => {
      if (outlineBudget.remaining <= 0) {
        return;
      }
      outlineBudget.remaining -= 1;
      const node = describeElement(child);
      node.children = buildOutline(child, depth - 1);
      output.push(node);
    });
    return output;
  };

  const body = document.body;
  const candidateSelector = [
    'header',
    'nav',
    'main',
    'aside',
    'footer',
    '[role="main"]',
    '[role="navigation"]',
    '[role="toolbar"]',
    '[contenteditable]',
    '[data-testid]',
    '[data-test]'
  ].join(',');

  const candidates = Array.from(document.querySelectorAll(candidateSelector))
    .slice(0, 48)
    .map((element) => describeElement(element));

  const count = (selector) => document.querySelectorAll(selector).length;
  const pathnameSegments = window.location.pathname
    .split('/')
    .filter((segment) => segment.length > 0);

  const report = {
    ok: true,
    schemaVersion: 1,
    adapter: 'yuque-hm-dom-inspector',
    origin: window.location.origin,
    pathDepth: pathnameSegments.length,
    hasHashRoute: window.location.hash.length > 0,
    readyState: document.readyState,
    language: document.documentElement.lang || '',
    direction: document.documentElement.dir || '',
    viewport: {
      width: window.innerWidth,
      height: window.innerHeight,
      devicePixelRatio: window.devicePixelRatio
    },
    counts: {
      elements: count('*'),
      headers: count('header'),
      navigation: count('nav,[role="navigation"]'),
      main: count('main,[role="main"]'),
      asides: count('aside'),
      buttons: count('button,[role="button"]'),
      links: count('a'),
      inputs: count('input,textarea,select'),
      editable: count('[contenteditable]'),
      iframes: count('iframe'),
      images: count('img')
    },
    editorSignals: {
      contentEditable: count('[contenteditable]') > 0,
      slate: count('[data-slate-editor]') > 0,
      lexical: count('[data-lexical-editor]') > 0,
      prosemirror: count('.ProseMirror') > 0,
      tiptap: count('[data-tiptap-editor]') > 0
    },
    bodyOutline: buildOutline(body, 3),
    candidates,
    privacy: {
      pageTextCaptured: false,
      inputValuesCaptured: false,
      fullUrlsCaptured: false,
      cookiesCaptured: false,
      browserStorageCaptured: false
    }
  };

  return JSON.stringify(report, null, 2);
})();
`;
