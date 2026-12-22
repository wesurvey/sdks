import { afterEach, describe, expect, test, vi } from 'vitest';
import { embedSystem } from '../src/index';

function createMockIframe() {
  const attrs = new Map<string, string>();
  const style: Record<string, string> = {};
  const remove = vi.fn();
  return {
    src: '',
    style,
    setAttribute: vi.fn((name: string, value: string) => {
      attrs.set(name, value);
    }),
    getAttribute: (name: string) => attrs.get(name),
    remove,
  } as unknown as HTMLIFrameElement & { remove: ReturnType<typeof vi.fn> };
}

function createMockContainer() {
  const children: unknown[] = [];
  return {
    children,
    appendChild: vi.fn((el: unknown) => {
      children.push(el);
      return el;
    }),
  } as unknown as HTMLElement & {
    children: unknown[];
    appendChild: ReturnType<typeof vi.fn>;
  };
}

afterEach(() => {
  vi.unstubAllGlobals();
});

describe('embedSystem', () => {
  test('mounts a default sandboxed iframe into an HTMLElement container', () => {
    const iframe = createMockIframe();
    const container = createMockContainer();
    vi.stubGlobal('document', {
      createElement: vi.fn(() => iframe),
    });

    const handle = embedSystem({
      url: 'https://wj.qq.com/s2/12345/abcd/',
      container,
    });

    expect(handle.iframe).toBe(iframe);
    expect(iframe.src).toBe('https://wj.qq.com/s2/12345/abcd/?wesurvey_sdk=1');
    expect(iframe.setAttribute).toHaveBeenCalledWith(
      'sandbox',
      'allow-same-origin allow-scripts allow-modals allow-downloads allow-forms allow-popups',
    );
    expect(iframe.setAttribute).toHaveBeenCalledWith(
      'allow',
      'fullscreen; clipboard-write; camera; microphone; geolocation',
    );
    expect(iframe.setAttribute).toHaveBeenCalledWith('allowfullscreen', 'true');
    expect(iframe.setAttribute).toHaveBeenCalledWith('frameborder', '0');
    expect(iframe.setAttribute).toHaveBeenCalledWith('title', 'WeSurvey');
    expect(iframe.style.display).toBe('block');
    expect(iframe.style.width).toBe('100%');
    expect(iframe.style.height).toBe('100%');
    expect(container.appendChild).toHaveBeenCalledWith(iframe);

    handle.destroy();
    expect(iframe.remove).toHaveBeenCalledTimes(1);
  });

  test('resolves a selector string container', () => {
    const iframe = createMockIframe();
    const container = createMockContainer();
    const querySelector = vi.fn(() => container);
    vi.stubGlobal('document', {
      createElement: vi.fn(() => iframe),
      querySelector,
    });

    embedSystem({
      url: 'https://example.com/embed',
      container: '#survey-root',
    });

    expect(querySelector).toHaveBeenCalledWith('#survey-root');
    expect(container.appendChild).toHaveBeenCalledWith(iframe);
  });

  test('supports a custom createElement factory', () => {
    const customIframe = createMockIframe();
    const container = createMockContainer();

    const handle = embedSystem({
      url: 'https://example.com/embed',
      container,
      createElement: () => customIframe,
    });

    expect(handle.iframe).toBe(customIframe);
    expect(customIframe.setAttribute).not.toHaveBeenCalled();
    expect(customIframe.src).toBe('https://example.com/embed?wesurvey_sdk=1');
  });

  test('appends wesurvey_sdk=1 idempotently and delivers validated events', () => {
    const iframe = createMockIframe();
    const contentWindow = {} as Window;
    Object.defineProperty(iframe, 'contentWindow', { value: contentWindow });
    const container = createMockContainer();
    let messageHandler: ((event: MessageEvent) => void) | undefined;
    const removeEventListener = vi.fn();

    vi.stubGlobal('document', {
      createElement: vi.fn(() => iframe),
    });
    vi.stubGlobal('window', {
      addEventListener: vi.fn((_name: string, handler: (event: MessageEvent) => void) => {
        messageHandler = handler;
      }),
      removeEventListener,
    });

    const onEvent = vi.fn();
    const handle = embedSystem({
      url: 'https://example.com/s2/1/abcd/?a=1&wesurvey_sdk=0#top',
      container,
      title: 'Customer Survey',
      onEvent,
    });

    expect(iframe.src).toBe('https://example.com/s2/1/abcd/?a=1&wesurvey_sdk=1#top');
    expect(iframe.setAttribute).toHaveBeenCalledWith('title', 'Customer Survey');

    // Ignores wrong origin or wrong source
    messageHandler?.({
      origin: 'https://evil.example.com',
      source: contentWindow,
      data: { source: 'wesurvey', version: 1, type: 'loaded' },
    } as MessageEvent);
    messageHandler?.({
      origin: 'https://example.com',
      source: {} as Window,
      data: { source: 'wesurvey', version: 1, type: 'loaded' },
    } as MessageEvent);
    // Ignores non-wesurvey payload
    messageHandler?.({
      origin: 'https://example.com',
      source: contentWindow,
      data: { source: 'other', version: 1, type: 'loaded' },
    } as MessageEvent);
    expect(onEvent).not.toHaveBeenCalled();

    // Accepts valid event
    const eventData = { source: 'wesurvey', version: 1, type: 'submitted', payload: { answer_hash: 'h1' } };
    messageHandler?.({
      origin: 'https://example.com',
      source: contentWindow,
      data: eventData,
    } as MessageEvent);
    expect(onEvent).toHaveBeenCalledWith(eventData);

    handle.destroy();
    expect(removeEventListener).toHaveBeenCalledWith('message', messageHandler);
  });

  test('throws when selector container is not found', () => {
    vi.stubGlobal('document', {
      querySelector: vi.fn(() => null),
    });

    expect(() =>
      embedSystem({
        url: 'https://example.com/embed',
        container: '#missing',
      }),
    ).toThrow('container element not found: #missing');
  });

  test('rejects empty, invalid, and unsafe URLs', () => {
    const container = createMockContainer();

    expect(() => embedSystem({ url: '   ', container })).toThrow(
      'url is required',
    );
    expect(() => embedSystem({ url: 'not-a-url', container })).toThrow(
      'invalid url: not-a-url',
    );
    expect(() =>
      embedSystem({ url: 'javascript:alert(1)', container }),
    ).toThrow('unsupported url protocol: javascript:');
    expect(() => embedSystem({ url: 'file:///etc/passwd', container })).toThrow(
      'unsupported url protocol: file:',
    );
  });
});
