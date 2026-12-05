import { webview } from '@kit.ArkWeb';
import { pasteboard } from '@kit.BasicServicesKit';
import { YUQUE_DOM_INSPECTION_SCRIPT } from '../web/YuqueDomInspector';
import { YUQUE_HOME_MENU_SCRIPT, YUQUE_HOME_STYLE_SCRIPT } from '../web/YuqueHomeAdapter';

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
  @State private pageLoaded: boolean = false;
  @State private menuBusy: boolean = false;
  @State private diagnosticBusy: boolean = false;
  @State private diagnosticsVisible: boolean = false;
  @State private diagnosticReport: string = '';

  private injectionScripts: Array<ScriptItem> = [
    {
      script: ROUTE_HOOK_SCRIPT,
      scriptRules: ['www.yuque.com']
    },
    {
      script: YUQUE_HOME_STYLE_SCRIPT,
      scriptRules: ['www.yuque.com', 'yuque.com']
    }
  ];

  private goBack(): void {
    if (this.webController.accessBackward()) {
      this.webController.backward();
    }
  }

  private refreshPage(): void {
    this.diagnosticsVisible = false;
    this.pageLoaded = false;
    this.webController.refresh();
  }

  private async triggerYuqueMenu(): Promise<void> {
    if (!this.pageLoaded || this.menuBusy) {
      return;
    }

    this.menuBusy = true;
    try {
      const result: string = await this.webController.runJavaScript(YUQUE_HOME_MENU_SCRIPT);
      const compactResult = result.replace(/\s/g, '');
      if (compactResult.includes('"ok":true')) {
        this.pageStatus = '菜单已切换';
      } else if (result.includes('unsupported-origin')) {
        this.pageStatus = '非语雀页面';
      } else if (result.includes('menu-not-unique')) {
        this.pageStatus = '菜单不唯一';
      } else if (result.includes('menu-not-connected')) {
        this.pageStatus = '菜单已失效';
      } else if (result.includes('menu-not-visible')) {
        this.pageStatus = '菜单不可用';
      } else if (result.includes('menu-not-found')) {
        this.pageStatus = '未找到菜单';
      } else {
        this.pageStatus = '菜单操作失败';
      }
    } catch {
      this.pageStatus = '菜单操作失败';
    } finally {
      this.menuBusy = false;
    }
  }

  private async inspectPage(): Promise<void> {
    if (!this.pageLoaded || this.diagnosticBusy) {
      return;
    }

    this.diagnosticBusy = true;
    try {
      const result: string = await this.webController.runJavaScript(YUQUE_DOM_INSPECTION_SCRIPT);
      this.diagnosticReport = result;
      this.diagnosticsVisible = true;
    } catch {
      this.diagnosticReport = JSON.stringify({
        ok: false,
        reason: 'inspection-failed',
        hint: '请确认语雀页面加载完成后重试。'
      }, null, 2);
      this.diagnosticsVisible = true;
    } finally {
      this.diagnosticBusy = false;
    }
  }

  private async copyDiagnosticReport(): Promise<void> {
    if (this.diagnosticReport.length === 0) {
      return;
    }

    try {
      const data = pasteboard.createData(
        pasteboard.MIMETYPE_TEXT_PLAIN,
        this.diagnosticReport
      );
      await pasteboard.getSystemPasteboard().setData(data);
      this.pageStatus = '诊断已复制';
    } catch {
      this.pageStatus = '复制失败';
    }
  }

  onBackPress(): boolean {
    if (this.diagnosticsVisible) {
      this.diagnosticsVisible = false;
      return true;
    }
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
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#202124');

        Button(this.menuBusy ? '…' : '菜单')
          .fontSize(11)
          .width(48)
          .height(32)
          .margin({ left: 6 })
          .enabled(this.pageLoaded && !this.menuBusy)
          .onClick(() => this.triggerYuqueMenu());

        Blank();

        Text(this.pageStatus)
          .fontSize(9)
          .fontColor('#7A8492')
          .width(52)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ right: 4 });

        Button('后退')
          .fontSize(11)
          .width(44)
          .height(32)
          .onClick(() => this.goBack());

        Button('刷新')
          .fontSize(11)
          .width(44)
          .height(32)
          .margin({ left: 3 })
          .onClick(() => this.refreshPage());

        Button(this.diagnosticBusy ? '采集' : '结构')
          .fontSize(11)
          .width(44)
          .height(32)
          .margin({ left: 3 })
          .enabled(this.pageLoaded && !this.diagnosticBusy)
          .onClick(() => this.inspectPage());
      }
      .width('100%')
      .height(56)
      .padding({ left: 12, right: 12 })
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
          this.pageLoaded = false;
          this.diagnosticsVisible = false;
        })
        .onPageEnd(() => {
          this.pageStatus = '已连接';
          this.pageLoaded = true;
        })
        .onErrorReceive(() => {
          this.pageStatus = '加载失败';
          this.pageLoaded = false;
        })
        .width('100%')
        .layoutWeight(1);

      if (this.diagnosticsVisible) {
        Column() {
          Row() {
            Text('页面结构诊断')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#202124');

            Blank();

            Button('复制报告')
              .fontSize(12)
              .height(32)
              .onClick(() => this.copyDiagnosticReport());

            Button('关闭')
              .fontSize(12)
              .height(32)
              .margin({ left: 6 })
              .onClick(() => {
                this.diagnosticsVisible = false;
              });
          }
          .width('100%')
          .height(44);

          Scroll() {
            Text(this.diagnosticReport)
              .fontSize(10)
              .fontColor('#334155')
              .fontFamily('monospace')
              .copyOption(CopyOptions.LocalDevice)
              .width('100%');
          }
          .layoutWeight(1)
          .width('100%');
        }
        .width('100%')
        .height('46%')
        .padding(12)
        .backgroundColor('#FFFFFF')
        .border({ width: 1, color: '#D8DEE8' });
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F6F8');
  }
}
