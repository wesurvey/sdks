import { NativeEventEmitter, NativeModules, Platform } from 'react-native';

export type WeSurveyPresentationMode = 'halfSheet' | 'fullScreen';

export type WeSurveyConfiguration = {
  presentationMode?: WeSurveyPresentationMode;
  portraitHeightFraction?: number;
  landscapeWidthFraction?: number;
  dismissOnSubmit?: boolean;
  dismissOnBackdrop?: boolean;
  extraAllowedHosts?: string[];
};

export type WeSurveyEventType =
  | 'loaded'
  | 'submitted'
  | 'dismissed'
  | 'failed'
  | (string & {});

export type WeSurveyEvent = {
  type: WeSurveyEventType;
  payload?: Record<string, unknown>;
};

type NativeWeSurvey = {
  present: (options: { url: string } & WeSurveyConfiguration) => Promise<void>;
  dismiss: () => Promise<void>;
};

const Native = NativeModules.WeSurvey as NativeWeSurvey | undefined;

function requireNative(): NativeWeSurvey {
  if (!Native) {
    throw new Error(
      Platform.OS === 'web'
        ? 'WeSurvey is not available on web.'
        : 'WeSurvey native module is not linked. Expo Go is not supported; use a custom native build.',
    );
  }
  return Native;
}

let activeSession: WeSurveySession | null = null;
let activeListener: { remove: () => void } | null = null;
let sharedEmitter: NativeEventEmitter | null = null;

function getEventEmitter(): NativeEventEmitter {
  if (!sharedEmitter) {
    sharedEmitter = new NativeEventEmitter(NativeModules.WeSurvey);
  }
  return sharedEmitter;
}

export class WeSurveySession {
  isPresented = true;
  private subscription: { remove: () => void } | null;

  constructor(subscription: { remove: () => void }) {
    this.subscription = subscription;
  }

  /**
   * 仅清理 JS 侧状态与订阅，供原生主动发出 `dismissed` 或 `present` 失败时复用。
   * 宿主显式关闭请调用 `dismiss()`。
   */
  release(): void {
    this.isPresented = false;
    const sub = this.subscription;
    this.subscription = null;
    if (activeSession === this) {
      activeSession = null;
      activeListener = null;
    }
    sub?.remove();
  }

  async dismiss(): Promise<void> {
    if (!this.isPresented) {
      return;
    }
    this.isPresented = false;
    try {
      await requireNative().dismiss();
    } catch (error) {
      this.release();
      throw error;
    }
  }
}

export const WeSurvey = {
  async present(options: {
    url: string;
    onEvent?: (event: WeSurveyEvent) => void;
  } & WeSurveyConfiguration): Promise<WeSurveySession> {
    const native = requireNative();
    const emitter = getEventEmitter();
    const payload = {
      url: options.url,
      presentationMode: options.presentationMode,
      portraitHeightFraction: options.portraitHeightFraction,
      landscapeWidthFraction: options.landscapeWidthFraction,
      dismissOnSubmit: options.dismissOnSubmit,
      dismissOnBackdrop: options.dismissOnBackdrop,
      extraAllowedHosts: options.extraAllowedHosts,
    };

    const attachSession = (): WeSurveySession => {
      let session: WeSurveySession | null = null;
      const subscription = emitter.addListener('WeSurveyEvent', (event: WeSurveyEvent) => {
        try {
          options.onEvent?.(event);
        } finally {
          if (event.type === 'dismissed') {
            session?.release();
          }
        }
      });
      session = new WeSurveySession(subscription);
      activeSession = session;
      activeListener = subscription;
      return session;
    };

    // 已有活动会话时先调用原生，避免并发 present 拦截或误释放旧会话事件。
    // 注：原生事件载荷暂不含 sessionId，present 成功至 JS 恢复期间的早期事件无法按会话精确区分。
    if (activeSession) {
      await native.present(payload);
      activeListener?.remove();
      activeListener = null;
      if (activeSession) {
        activeSession.isPresented = false;
        activeSession = null;
      }
      return attachSession();
    }

    const session = attachSession();
    try {
      await native.present(payload);
    } catch (error) {
      session.release();
      throw error;
    }
    return session;
  },
};
