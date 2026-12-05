import { webview } from '@kit.ArkWeb';

const YUQUE_HOME_URL: string = 'https://www.yuque.com/';

const ROUTE_HOOK_SCRIPT: string = `
(() => {
  const marker = '__YUQUE_HM_ROUTE_HOOK_V1__';
  if (window[marker]) {
    return;
  }
  Object.defineProperty(window, marker, {
    value: true,
    configurable: false
  });

  const emitRouteChange = () => {
    window.dispatchEvent(new CustomEvent('yuque-hm:route-change', {
      detail: {
        href: window.location.href,
        pathname: window.location.pathname
      }
    }));
  };

  ['pushState', 'replaceState'].forEach((method) => {
    const original = window.history[method];
    window.history[method] = function () {
      const result = original.apply(this, arguments);
      Promise.resolve().then(emitRouteChange);
      return result;
    };
  });

  window.addEventListener('popstate', emitRouteChange);
  emitRouteChange();
})();
`;

@Entry
@Component
struct Index {
  private webController: webview.WebviewController = new webview.WebviewController();

  @State private pageStatus: string = '正在连接';

  private injectionScripts: Array<ScriptItem> = [
    {
      script: ROUTE_HOOK_SCRIPT,
      scriptRules: ['www.yuque.com']
    }
  ];

  private goBack(): void {
    if (this.webController.accessBackward()) {
      this.webController.backward();
    }
  }

  private refreshPage(): void {
    this.webController.refresh();
  }

  onBackPress(): boolean {
    if (this.webController.accessBackward()) {
      this.webController.backward();
      return true;
    }
    return false;
  }

  build() {
    Column() {
      Row() {
        Text('语雀 HM')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#202124');

        Blank();

        Text(this.pageStatus)
          .fontSize(12)
          .fontColor('#7A8492')
          .margin({ right: 8 });

        Button('后退')
          .onClick(() => this.goBack());

        Button('刷新')
          .margin({ left: 8 })
          .onClick(() => this.refreshPage());
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .backgroundColor('#FFFFFF');

      Web({
        src: YUQUE_HOME_URL,
        controller: this.webController
      })
        .javaScriptAccess(true)
        .domStorageAccess(true)
        .imageAccess(true)
        .runJavaScriptOnDocumentStart(this.injectionScripts)
        .onPageBegin(() => {
          this.pageStatus = '加载中';
        })
        .onPageEnd(() => {
          this.pageStatus = '已连接';
        })
        .onErrorReceive(() => {
          this.pageStatus = '加载失败';
        })
        .width('100%')
        .layoutWeight(1);
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F6F8');
  }
}
