import { ComponentContent, window } from '@kit.ArkUI';
import { UIContext } from '@ohos.arkui.UIContext';
import { webview } from '@kit.ArkWeb';
import { navigationError, WeSurveyConfiguration, WeSurveyPresentationMode } from './Configuration';
import { WeSurveyEvent } from './Event';
import { handleShowFileSelector } from './FileSelector';
import { handleGeolocationShow, handlePermissionRequest } from './PermissionHandler';

const USER_AGENT_PRODUCT = 'WeSurveySDK/0.1.0';
const DIM_COLOR = 'rgba(0,0,0,0.4)';
const SHEET_RADIUS = 12;

export interface WeSurveySessionHost {
  handleBridgeMessage(raw: string): void;
  emit(event: WeSurveyEvent): void;
  dismissWithReason(reason: string): void;
}

export class SurveyOverlayParams {
  url: string = '';
  session?: WeSurveySessionHost;
  configuration: WeSurveyConfiguration = new WeSurveyConfiguration();
  allowedHosts: string[] = [];
}

class WeSurveyJsBridge {
  session?: WeSurveySessionHost;

  postMessage(json: string): void {
    this.session?.handleBridgeMessage(json);
  }
}

@Component
struct SurveyWeb {
  @Prop url: string = '';
  session?: WeSurveySessionHost;
  allowedHosts: string[] = [];
  private controller: webview.WebviewController = new webview.WebviewController();
  private bridge: WeSurveyJsBridge = new WeSurveyJsBridge();

  aboutToAppear(): void {
    this.bridge.session = this.session;
  }

  build() {
    // 直接以目标 url 作为初始 src，避免 onControllerAttached 中手动 loadUrl 被初始 about:blank 中止。
    Web({ src: this.url, controller: this.controller })
      .width('100%')
      .height('100%')
      .javaScriptAccess(true)
      .domStorageAccess(true)
      .fileAccess(false)
      .geolocationAccess(true)
      .mediaPlayGestureAccess(false)
      .onControllerAttached(() => {
        try {
          const current = this.controller.getUserAgent();
          this.controller.setCustomUserAgent(`${current} ${USER_AGENT_PRODUCT}`);
        } catch (_error) {
        }
        try {
          this.controller.registerJavaScriptProxy(this.bridge, 'WeSurvey', ['postMessage']);
        } catch (_error) {
        }
      })
      .onErrorReceive((event) => {
        if (!event.request.isMainFrame()) {
          return;
        }
        this.session?.emit({
          source: 'wesurvey',
          version: 1,
          type: 'failed',
          payload: { code: 'load_failed', message: event.error.getErrorInfo() },
        });
      })
      .onHttpErrorReceive((event) => {
        if (!event.request.isMainFrame()) {
          return;
        }
        const code = event.response.getResponseCode();
        if (code >= 400) {
          this.session?.emit({
            source: 'wesurvey',
            version: 1,
            type: 'failed',
            payload: { code: 'load_failed', message: `http_${code}` },
          });
        }
      })
      .onLoadIntercept((event) => {
        const request = event.data;
        if (!request.isMainFrame()) {
          return false;
        }
        const blocked = navigationError(request.getRequestUrl(), this.allowedHosts);
        if (blocked) {
          this.session?.emit({
            source: 'wesurvey',
            version: 1,
            type: 'failed',
            payload: { code: blocked.code, message: blocked.message },
          });
          return true;
        }
        return false;
      })
      .onSslErrorEventReceive((event) => {
        try {
          event.handler.handleCancel();
        } catch (_error) {
        }
        this.session?.emit({
          source: 'wesurvey',
          version: 1,
          type: 'failed',
          payload: { code: 'load_failed', message: 'ssl_error' },
        });
      })
      .onShowFileSelector((event) => {
        return handleShowFileSelector(this.getUIContext(), event);
      })
      .onGeolocationShow((event) => {
        handleGeolocationShow(this.getUIContext(), event, this.allowedHosts);
      })
      .onGeolocationHide(() => {
      })
      .onPermissionRequest((event) => {
        handlePermissionRequest(this.getUIContext(), event, this.allowedHosts);
      })
      .onRenderExited((event) => {
        this.session?.emit({
          source: 'wesurvey',
          version: 1,
          type: 'failed',
          payload: { code: 'load_failed', message: `render_exited:${event.renderExitReason}` },
        });
        this.session?.dismissWithReason('error');
      })
  }
}

@Component
export struct SurveyOverlay {
  @Prop url: string = '';
  session?: WeSurveySessionHost;
  configuration: WeSurveyConfiguration = new WeSurveyConfiguration();
  allowedHosts: string[] = [];
  @State isPortrait: boolean = true;
  @State topSafeArea: number = 0;
  @State bottomSafeArea: number = 0;
  @State leftSafeArea: number = 0;
  @State rightSafeArea: number = 0;
  private hostWindow?: window.Window;
  private destroyed: boolean = false;
  private readonly avoidAreaListener = (data: window.AvoidAreaOptions): void => {
    if (
      data.type === window.AvoidAreaType.TYPE_SYSTEM ||
      data.type === window.AvoidAreaType.TYPE_CUTOUT ||
      data.type === window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR
    ) {
      this.refreshSafeArea();
    }
  };

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (!context) {
      return;
    }
    window.getLastWindow(context).then((win: window.Window) => {
      if (this.destroyed) {
        return;
      }
      this.hostWindow = win;
      this.refreshSafeArea();
      win.on('avoidAreaChange', this.avoidAreaListener);
    }).catch(() => {
    });
  }

  aboutToDisappear(): void {
    this.destroyed = true;
    try {
      this.hostWindow?.off('avoidAreaChange', this.avoidAreaListener);
    } catch (_error) {
    }
    this.hostWindow = undefined;
  }

  // openCustomDialog 会铺满整个窗口，全屏和横屏半屏顶部会落入状态栏/挖孔区，需要主动避让。
  private refreshSafeArea(): void {
    const win = this.hostWindow;
    if (!win) {
      return;
    }
    try {
      const uiContext = this.getUIContext();
      const systemArea = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      const cutoutArea = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_CUTOUT);
      const navArea = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
      const topPx = Math.max(systemArea.topRect.height, cutoutArea.topRect.height);
      const bottomPx = Math.max(systemArea.bottomRect.height, navArea.bottomRect.height);
      const leftPx = Math.max(systemArea.leftRect.width, cutoutArea.leftRect.width);
      const rightPx = Math.max(systemArea.rightRect.width, cutoutArea.rightRect.width);
      this.topSafeArea = uiContext.px2vp(topPx);
      this.bottomSafeArea = uiContext.px2vp(bottomPx);
      this.leftSafeArea = uiContext.px2vp(leftPx);
      this.rightSafeArea = uiContext.px2vp(rightPx);
    } catch (_error) {
    }
  }

  private needsTopInset(): boolean {
    return this.isFullScreen() || !this.isPortrait;
  }

  private isFullScreen(): boolean {
    return this.configuration.presentationMode === WeSurveyPresentationMode.FullScreen;
  }

  private sheetWidth(): string {
    if (this.isFullScreen() || this.isPortrait) {
      return '100%';
    }
    return `${Math.round(this.configuration.clampedLandscape() * 100)}%`;
  }

  private sheetHeight(): string {
    if (this.isFullScreen() || !this.isPortrait) {
      return '100%';
    }
    return `${Math.round(this.configuration.clampedPortrait() * 100)}%`;
  }

  private sheetAlign(): Alignment {
    if (this.isFullScreen()) {
      return Alignment.Center;
    }
    return this.isPortrait ? Alignment.Bottom : Alignment.End;
  }

  build() {
    Stack({ alignContent: this.sheetAlign() }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(this.isFullScreen() ? Color.Transparent : DIM_COLOR)
        .onClick(() => {
          if (!this.isFullScreen() && this.configuration.dismissOnBackdrop) {
            this.session?.dismissWithReason('user');
          }
        })

      Column() {
        Row() {
          Blank()
          Text('×')
            .fontSize(28)
            .width(44)
            .height(44)
            .textAlign(TextAlign.Center)
            .accessibilityText('Close')
            .onClick(() => {
              this.session?.dismissWithReason('user');
            })
        }
        .width('100%')
        .padding({ right: 4 })

        SurveyWeb({
          url: this.url,
          session: this.session,
          allowedHosts: this.allowedHosts,
        })
          .layoutWeight(1)
      }
      .width(this.sheetWidth())
      .height(this.sheetHeight())
      .padding({
        top: this.needsTopInset() ? this.topSafeArea : 0,
        bottom: this.bottomSafeArea,
        left: this.isFullScreen() || this.isPortrait ? this.leftSafeArea : 0,
        right: this.rightSafeArea,
      })
      .backgroundColor(Color.White)
      .borderRadius(this.isFullScreen() ? 0 : SHEET_RADIUS)
      .clip(true)
      .onClick(() => {
      })
    }
    .width('100%')
    .height('100%')
    .onAreaChange((_oldValue, newValue) => {
      this.isPortrait = Number(newValue.height) >= Number(newValue.width);
    })
  }
}

@Builder
function surveyOverlayBuilder(params: SurveyOverlayParams) {
  SurveyOverlay({
    url: params.url,
    session: params.session,
    configuration: params.configuration,
    allowedHosts: params.allowedHosts,
  })
}

export function createSurveyOverlayContent(
  uiContext: UIContext,
  params: SurveyOverlayParams,
): ComponentContent<SurveyOverlayParams> {
  return new ComponentContent(uiContext, wrapBuilder(surveyOverlayBuilder), params);
}
