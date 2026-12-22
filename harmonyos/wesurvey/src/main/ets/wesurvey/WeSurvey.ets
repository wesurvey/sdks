import { UIContext } from '@ohos.arkui.UIContext';
import {
  appendSdkQuery,
  assertHttps,
  collectAllowedHosts,
  WeSurveyConfiguration,
} from './Configuration';
import { WeSurveyEvent, parseWeSurveyEvent } from './Event';
import { WeSurveyException } from './Error';
import {
  createSurveyOverlayContent,
  SurveyOverlayParams,
  WeSurveySessionHost,
} from './SurveySheet';

export type WeSurveyEventHandler = (event: WeSurveyEvent) => void;

export interface WeSurveyPresentOptions {
  uiContext: UIContext;
  url: string;
  configuration?: WeSurveyConfiguration;
  onEvent?: WeSurveyEventHandler;
}

export class WeSurveySession implements WeSurveySessionHost {
  isPresented: boolean = false;
  private onEvent?: WeSurveyEventHandler;
  private configuration: WeSurveyConfiguration;
  private closeSheet?: () => void;
  private didDismiss: boolean = false;

  constructor(configuration: WeSurveyConfiguration, onEvent?: WeSurveyEventHandler) {
    this.configuration = configuration;
    this.onEvent = onEvent;
  }

  dismiss(): void {
    this.dismissWithReason('host');
  }

  dismissWithReason(reason: string): void {
    if (!this.isPresented) {
      return;
    }
    this.isPresented = false;
    WeSurvey.clearCurrent(this);
    if (this.closeSheet) {
      this.closeSheet();
    }
    this.emit({
      source: 'wesurvey',
      version: 1,
      type: 'dismissed',
      payload: { reason: reason },
    });
  }

  emit(event: WeSurveyEvent): void {
    if (event.type === 'dismissed') {
      if (this.didDismiss) {
        return;
      }
      this.didDismiss = true;
    }
    if (this.onEvent) {
      this.onEvent(event);
    }
  }

  handleBridgeMessage(raw: string): void {
    const event = parseWeSurveyEvent(raw);
    if (!event) {
      return;
    }
    this.emit(event);
    const autoClose = event.payload?.auto_close !== false;
    if (event.type === 'submitted' && this.configuration.dismissOnSubmit && autoClose) {
      this.dismissWithReason('submitted');
    }
  }

  bindCloser(closeSheet: () => void): void {
    this.closeSheet = closeSheet;
    this.isPresented = true;
  }
}

/**
 * HarmonyOS 需要由宿主传入 UIContext（页面 this.getUIContext()）。
 * 使用全屏自定义 Dialog 承载 Web，以同时支持 halfSheet 与 fullScreen。
 */
export class WeSurvey {
  private static current?: WeSurveySession;

  static clearCurrent(session: WeSurveySession): void {
    if (WeSurvey.current === session) {
      WeSurvey.current = undefined;
    }
  }

  static present(options: WeSurveyPresentOptions): WeSurveySession {
    if (WeSurvey.current?.isPresented) {
      throw WeSurveyException.alreadyPresented();
    }
    if (!options.uiContext) {
      throw WeSurveyException.missingPresenter();
    }
    assertHttps(options.url);
    const configuration = options.configuration ?? new WeSurveyConfiguration();
    const prepared = appendSdkQuery(options.url);
    const session = new WeSurveySession(configuration, options.onEvent);
    const params = new SurveyOverlayParams();
    params.url = prepared;
    params.session = session;
    params.configuration = configuration;
    params.allowedHosts = collectAllowedHosts(prepared, configuration.extraAllowedHosts);
    const content = createSurveyOverlayContent(options.uiContext, params);
    const prompt = options.uiContext.getPromptAction();
    // openCustomDialog(ComponentContent) 返回 Promise<void>，关闭时直接传入同一 content。
    let closed = false;
    let opened = false;
    session.bindCloser(() => {
      if (closed) {
        return;
      }
      closed = true;
      if (opened) {
        try {
          prompt.closeCustomDialog(content).catch(() => {
          });
        } catch (_error) {
        }
      }
    });
    WeSurvey.current = session;
    prompt.openCustomDialog(content, {
      alignment: DialogAlignment.Center,
      autoCancel: false,
      isModal: true,
      maskColor: Color.Transparent,
      onDidDisappear: () => {
        closed = true;
        session.dismissWithReason('user');
      },
    }).then(() => {
      opened = true;
      if (closed) {
        try {
          prompt.closeCustomDialog(content).catch(() => {
          });
        } catch (_error) {
        }
      }
    }).catch((error: Error) => {
      closed = true;
      session.isPresented = false;
      WeSurvey.clearCurrent(session);
      session.emit({
        source: 'wesurvey',
        version: 1,
        type: 'failed',
        payload: { code: 'load_failed', message: `${error}` },
      });
      session.emit({
        source: 'wesurvey',
        version: 1,
        type: 'dismissed',
        payload: { reason: 'error' },
      });
    });
    return session;
  }
}
