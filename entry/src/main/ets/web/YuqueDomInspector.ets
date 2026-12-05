export const YUQUE_DOM_INSPECTION_SCRIPT: string = `
(() => {
  const hostname = window.location.hostname.toLowerCase();
  if (window.location.protocol !== 'https:' ||
      (hostname !== 'www.yuque.com' && hostname !== 'yuque.com')) {
    return JSON.stringify({
      ok: false,
      reason: 'unsupported-origin',
      schemaVersion: 2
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

    const tag = element.tagName.toLowerCase();
    return {
      tag,
      id: safeToken(element.id),
      classes,
      role: safeToken(element.getAttribute('role')),
      dataAttributes,
      hasAriaLabel: element.hasAttribute('aria-label'),
      childCount: element.children.length,
      editable: element.isContentEditable,
      link: tag === 'a',
      button: tag === 'button' || element.getAttribute('role') === 'button',
      input: ['input', 'textarea', 'select'].includes(tag),
      visible: rect.width > 0 && rect.height > 0 &&
        style.display !== 'none' && style.visibility !== 'hidden',
      size: {
        width: Math.round(rect.width),
        height: Math.round(rect.height)
      }
    };
  };

  const pathToken = (element) => {
    const tag = element.tagName.toLowerCase();
    const id = safeToken(element.id);
    const classes = Array.from(element.classList)
      .slice(0, 2)
      .map((name) => safeToken(name))
      .filter((name) => name.length > 0);
    const testId = safeToken(element.getAttribute('data-testid'));
    let token = tag;
    if (id.length > 0) {
      token += '#' + id;
    }
    if (classes.length > 0) {
      token += '.' + classes.join('.');
    }
    if (testId.length > 0) {
      token += '[testid=' + testId + ']';
    }
    return token;
  };

  // Breadth-first traversal keeps the report representative across sibling
  // regions instead of spending the whole node budget on one deep branch.
  const buildFocusedTree = (root, maxDepth, maxNodes) => {
    if (!root) {
      return {
        available: false,
        nodes: [],
        nodesOmitted: 0
      };
    }

    const rootPath = pathToken(root);
    const queue = [{
      element: root,
      parentIndex: -1,
      depth: 0,
      path: rootPath
    }];
    const nodes = [];
    let cursor = 0;

    while (cursor < queue.length && nodes.length < maxNodes) {
      const current = queue[cursor++];
      const index = nodes.length;
      const node = describeElement(current.element);
      node.index = index;
      node.parentIndex = current.parentIndex;
      node.depth = current.depth;
      node.path = current.path;
      node.childrenOmitted = 0;
      nodes.push(node);

      if (current.depth >= maxDepth) {
        continue;
      }

      const children = Array.from(current.element.children);
      const selectedChildren = children.slice(0, 12);
      node.childrenOmitted = Math.max(0, children.length - selectedChildren.length);
      selectedChildren.forEach((child) => {
        queue.push({
          element: child,
          parentIndex: index,
          depth: current.depth + 1,
          path: current.path + ' > ' + pathToken(child)
        });
      });
    }

    return {
      available: true,
      maxDepth,
      maxNodes,
      nodes,
      nodesOmitted: Math.max(0, queue.length - cursor)
    };
  };

  const count = (selector) => document.querySelectorAll(selector).length;
  const landmarkSelectors = [
    '#ReactApp',
    '.m-wrapper',
    '#header.m-header',
    '.m-content',
    '[data-testid="dashboard-index"]',
    '[data-testid="footer"]'
  ];
  const landmarks = landmarkSelectors.map((selector) => {
    const matches = Array.from(document.querySelectorAll(selector)).slice(0, 4);
    return {
      selector,
      matchCount: count(selector),
      matches: matches.map((element) => describeElement(element))
    };
  });

  const focusRoot = document.querySelector('#ReactApp') ||
    document.querySelector('.m-wrapper') ||
    document.body;
  const pathnameSegments = window.location.pathname
    .split('/')
    .filter((segment) => segment.length > 0);

  const report = {
    ok: true,
    schemaVersion: 2,
    adapter: 'yuque-hm-dom-inspector',
    host: hostname,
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
    shellSignals: {
      reactRoot: count('#ReactApp') > 0,
      mobileWrapper: count('.m-wrapper') > 0,
      mobileHeader: count('#header.m-header') > 0,
      mobileContent: count('.m-content') > 0,
      dashboard: count('[data-testid="dashboard-index"]') > 0,
      footer: count('[data-testid="footer"]') > 0
    },
    editorSignals: {
      contentEditable: count('[contenteditable]') > 0,
      slate: count('[data-slate-editor]') > 0,
      lexical: count('[data-lexical-editor]') > 0,
      prosemirror: count('.ProseMirror') > 0,
      tiptap: count('[data-tiptap-editor]') > 0
    },
    landmarks,
    appTree: buildFocusedTree(focusRoot, 5, 120),
    privacy: {
      pageTextCaptured: false,
      inputValuesCaptured: false,
      fullUrlsCaptured: false,
      linkDestinationsCaptured: false,
      cookiesCaptured: false,
      browserStorageCaptured: false,
      domMutated: false
    }
  };

  return JSON.stringify(report, null, 2);
})();
`;
