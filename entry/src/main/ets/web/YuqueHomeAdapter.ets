export const YUQUE_HOME_MENU_SCRIPT: string = `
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
  if (!(target instanceof HTMLElement)) {
    return JSON.stringify({
      ok: false,
      reason: 'menu-not-html-element'
    });
  }

  const rect = target.getBoundingClientRect();
  const style = window.getComputedStyle(target);
  if (rect.width <= 0 || rect.height <= 0 ||
      style.display === 'none' || style.visibility === 'hidden') {
    return JSON.stringify({
      ok: false,
      reason: 'menu-not-visible'
    });
  }

  // Reuse Yuque's own React click handler; do not reconstruct its drawer.
  target.click();
  return JSON.stringify({
    ok: true,
    action: 'menu-click-dispatched'
  });
})();
`;
