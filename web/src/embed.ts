const DEFAULT_SANDBOX =
  'allow-same-origin allow-scripts allow-modals allow-downloads allow-forms allow-popups';
const DEFAULT_ALLOW =
  'fullscreen; clipboard-write; camera; microphone; geolocation';
const SDK_QUERY_NAME = 'wesurvey_sdk';
const SDK_QUERY_VALUE = '1';

export type WeSurveyEventType =
  | 'loaded'
  | 'submitted'
  | 'dismissed'
  | 'failed'
  | (string & {});

/** Event posted by the embedded WeSurvey page via `window.parent.postMessage`. */
export interface WeSurveyEvent {
  source: 'wesurvey';
  version: 1;
  type: WeSurveyEventType;
  payload?: Record<string, unknown>;
}

/** Options for {@link embedSystem}. */
export interface EmbedSystemOptions {
  /** Target WeSurvey URL (`http:` or `https:`). */
  url: string;
  /** Container element or CSS selector passed to `document.querySelector`. */
  container: HTMLElement | string;
  /** Accessible title set on the default `<iframe>`. */
  title?: string;
  /** Optional callback receiving validated WeSurvey events from the embedded page. */
  onEvent?: (event: WeSurveyEvent) => void;
  /** Optional factory to customize the created `<iframe>` element. */
  createElement?: () => HTMLIFrameElement;
}

/** Handle returned by {@link embedSystem}. */
export interface EmbedSystemHandle {
  /** The mounted `<iframe>` element. */
  iframe: HTMLIFrameElement;
  /** Removes the `<iframe>` and cleans up message listeners (idempotent). */
  destroy: () => void;
}

function validateAndPrepareUrl(rawUrl: string): { url: string; origin: string } {
  const trimmed = rawUrl.trim();
  if (!trimmed) {
    throw new Error('url is required');
  }
  let parsed: URL;
  try {
    parsed = new URL(trimmed);
  } catch {
    throw new Error(`invalid url: ${rawUrl}`);
  }
  if (parsed.protocol !== 'https:' && parsed.protocol !== 'http:') {
    throw new Error(`unsupported url protocol: ${parsed.protocol}`);
  }
  parsed.searchParams.set(SDK_QUERY_NAME, SDK_QUERY_VALUE);
  return { url: parsed.toString(), origin: parsed.origin };
}

function resolveContainer(container: HTMLElement | string): HTMLElement {
  if (typeof container !== 'string') {
    return container;
  }
  if (typeof document === 'undefined') {
    throw new Error('document is not available in the current environment');
  }
  const element = document.querySelector<HTMLElement>(container);
  if (!element) {
    throw new Error(`container element not found: ${container}`);
  }
  return element;
}

function defaultCreateIframe(title?: string): HTMLIFrameElement {
  const iframe = document.createElement('iframe');
  iframe.setAttribute('sandbox', DEFAULT_SANDBOX);
  iframe.setAttribute('allow', DEFAULT_ALLOW);
  iframe.setAttribute('allowfullscreen', 'true');
  iframe.setAttribute('frameborder', '0');
  iframe.setAttribute('title', title ?? 'WeSurvey');
  iframe.style.display = 'block';
  iframe.style.width = '100%';
  iframe.style.height = '100%';
  iframe.style.border = '0';
  return iframe;
}

function isWeSurveyEvent(data: unknown): data is WeSurveyEvent {
  if (!data || typeof data !== 'object') {
    return false;
  }
  const candidate = data as Record<string, unknown>;
  return (
    candidate.source === 'wesurvey' &&
    candidate.version === 1 &&
    typeof candidate.type === 'string'
  );
}

/**
 * Embeds a WeSurvey page URL into a host container element via an `<iframe>`.
 */
export const embedSystem = (options: EmbedSystemOptions): EmbedSystemHandle => {
  const { url, origin } = validateAndPrepareUrl(options.url);
  const containerElement = resolveContainer(options.container);
  const iframe = (options.createElement ?? (() => defaultCreateIframe(options.title)))();

  let cleanupListener: (() => void) | undefined;
  if (options.onEvent && typeof window !== 'undefined' && typeof window.addEventListener === 'function') {
    const handleMessage = (event: MessageEvent) => {
      if (event.origin !== origin) {
        return;
      }
      if (iframe.contentWindow && event.source !== iframe.contentWindow) {
        return;
      }
      if (!isWeSurveyEvent(event.data)) {
        return;
      }
      options.onEvent?.(event.data);
    };
    window.addEventListener('message', handleMessage);
    cleanupListener = () => {
      window.removeEventListener('message', handleMessage);
    };
  }

  iframe.src = url;
  containerElement.appendChild(iframe);

  return {
    iframe,
    destroy: () => {
      cleanupListener?.();
      cleanupListener = undefined;
      iframe.remove();
    },
  };
};
