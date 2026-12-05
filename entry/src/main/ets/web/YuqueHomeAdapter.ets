export const YUQUE_HOME_STYLE_SCRIPT: string = \`
(() => {
  const hostname = window.location.hostname.toLowerCase();
  if (window.location.protocol !== 'https:' ||
      (hostname !== 'www.yuque.com' && hostname !== 'yuque.com')) {
    return 'unsupported-origin';
  }

  const styleId = 'yuque-hm-native-menu-style-v1';
  const css = '#ReactApp .m-wrapper > #header.m-header .navi-left > .btn-burger {' +
    'visibility: hidden !important;' +
    'pointer-events: none !important;' +
    '}';

  const installStyle = () => {
    if (document.getElementById(styleId)) {
      return true;
    }
    if (!document.head) {
      return false;
    }

    const style = document.createElement('style');
    style.id = styleId;
    style.appendChild(document.createTextNode(css));
    document.head.appendChild(style);
    return true;
  };

  if (installStyle()) {
    return 'style-installed';
  }

  const observer = new MutationObserver(() => {
    if (installStyle()) {
      observer.disconnect();
    }
  });
  observer.observe(document, {
    childList: true,
    subtree: true
  });
  return 'style-pending';
})();
\`;

export const YUQUE_HOME_MENU_SCRIPT: string = \`
(() => {
  const hostname = window.location.hostname.toLowerCase();
  if (window.location.protocol !== 'https:' ||
      (hostname !== 'www.yuque.com' && hostname !== 'yuque.com')) {
    return JSON.stringify({
      ok: false,
      reason: 'unsupported-origin'
    });
  }

  const selector = '#ReactApp .m-wrapper > #header.m-header .navi-left > .btn-burger';
  const matches = document.querySelectorAll(selector);
  if (matches.length !== 1) {
    return JSON.stringify({
      ok: false,
      reason: matches.length === 0 ? 'menu-not-found' : 'menu-not-unique',
      matchCount: matches.length
    });
  }

  const target = matches[0];
  if (!(target instanceof HTMLElement) || !target.isConnected) {
    return JSON.stringify({
      ok: false,
      reason: 'menu-not-connected'
    });
  }

  const rect = target.getBoundingClientRect();
  const style = window.getComputedStyle(target);
  if (rect.width <= 0 || rect.height <= 0 || style.display === 'none') {
    return JSON.stringify({
      ok: false,
      reason: 'menu-not-visible'
    });
  }

  // The web control is visually hidden by the native-menu stylesheet.
  // HTMLElement.click() still dispatches the original React click handler.
  target.click();
  return JSON.stringify({
    ok: true,
    action: 'menu-toggle-dispatched'
  });
})();
\`;
