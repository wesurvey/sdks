const mockRemove = jest.fn(() => {
  capturedListener = null;
});
let capturedListener: ((event: { type: string; payload?: Record<string, unknown> }) => void) | null =
  null;

jest.mock('react-native', () => {
  const present = jest.fn(async () => undefined);
  const dismiss = jest.fn(async () => undefined);
  const addListener = jest.fn((_name: string, listener: typeof capturedListener) => {
    capturedListener = listener;
    return { remove: mockRemove };
  });
  return {
    NativeModules: {
      WeSurvey: {
        present,
        dismiss,
        addListener: jest.fn(),
        removeListeners: jest.fn(),
      },
    },
    NativeEventEmitter: jest.fn().mockImplementation(() => ({ addListener })),
    Platform: { OS: 'ios' },
  };
});

import { NativeEventEmitter, NativeModules } from 'react-native';

const present = NativeModules.WeSurvey.present as jest.Mock;
const dismiss = NativeModules.WeSurvey.dismiss as jest.Mock;
const NativeEventEmitterMock = NativeEventEmitter as jest.Mock;

describe('WeSurvey RN wrapper', () => {
  beforeEach(() => {
    present.mockClear();
    dismiss.mockClear();
    mockRemove.mockClear();
    capturedListener = null;
  });

  afterEach(() => {
    capturedListener?.({ type: 'dismissed', payload: { reason: 'teardown' } });
    capturedListener = null;
  });

  it('present 把 url 和 fullScreen 交给原生', async () => {
    const { WeSurvey } = await import('../index');
    await WeSurvey.present({
      url: 'https://example.com/s2/1/abcd/',
      presentationMode: 'fullScreen',
    });
    expect(present).toHaveBeenCalledWith(
      expect.objectContaining({
        url: 'https://example.com/s2/1/abcd/',
        presentationMode: 'fullScreen',
      }),
    );
  });

  it('present 转发 extraAllowedHosts', async () => {
    const { WeSurvey } = await import('../index');
    await WeSurvey.present({
      url: 'https://example.com/s2/1/abcd/',
      extraAllowedHosts: ['custom.example'],
    });
    expect(present).toHaveBeenCalledWith(
      expect.objectContaining({
        extraAllowedHosts: ['custom.example'],
      }),
    );
  });

  it('收到原生 dismissed 事件后释放 session 并移除监听', async () => {
    const { WeSurvey } = await import('../index');
    const onEvent = jest.fn();
    const session = await WeSurvey.present({
      url: 'https://example.com/s2/1/abcd/',
      onEvent,
    });
    expect(session.isPresented).toBe(true);

    capturedListener?.({ type: 'dismissed', payload: { reason: 'user' } });
    expect(onEvent).toHaveBeenCalledWith({ type: 'dismissed', payload: { reason: 'user' } });
    expect(session.isPresented).toBe(false);
    expect(mockRemove).toHaveBeenCalledTimes(1);

    await session.dismiss();
    expect(dismiss).not.toHaveBeenCalled();
  });

  it('并发 present 失败时不会干扰已展示会话的事件与状态', async () => {
    const { WeSurvey } = await import('../index');
    const onEvent = jest.fn();
    const first = await WeSurvey.present({
      url: 'https://example.com/s2/1/abcd/',
      onEvent,
    });

    present.mockRejectedValueOnce(new Error('already_presented'));
    await expect(
      WeSurvey.present({
        url: 'https://example.com/s2/2/efgh/',
        onEvent: jest.fn(),
      }),
    ).rejects.toThrow('already_presented');

    expect(first.isPresented).toBe(true);
    expect(mockRemove).not.toHaveBeenCalled();

    capturedListener?.({ type: 'dismissed', payload: { reason: 'user' } });
    expect(onEvent).toHaveBeenCalledWith({ type: 'dismissed', payload: { reason: 'user' } });
    expect(first.isPresented).toBe(false);
    expect(mockRemove).toHaveBeenCalledTimes(1);
  });

  it('onEvent 处理 dismissed 时抛错仍释放 session', async () => {
    const { WeSurvey } = await import('../index');
    const session = await WeSurvey.present({
      url: 'https://example.com/s2/1/abcd/',
      onEvent: (event) => {
        if (event.type === 'dismissed') {
          throw new Error('host callback boom');
        }
      },
    });

    expect(() => {
      capturedListener?.({ type: 'dismissed', payload: { reason: 'user' } });
    }).toThrow('host callback boom');
    expect(session.isPresented).toBe(false);
    expect(mockRemove).toHaveBeenCalledTimes(1);
  });

  it('显式调用 dismiss 时保留监听直至收到原生 dismissed 事件', async () => {
    const { WeSurvey } = await import('../index');
    const onEvent = jest.fn();
    const session = await WeSurvey.present({
      url: 'https://example.com/s2/1/abcd/',
      onEvent,
    });

    await session.dismiss();
    expect(session.isPresented).toBe(false);
    expect(dismiss).toHaveBeenCalledTimes(1);
    expect(mockRemove).not.toHaveBeenCalled();

    await session.dismiss();
    expect(dismiss).toHaveBeenCalledTimes(1);

    capturedListener?.({ type: 'dismissed', payload: { reason: 'host' } });
    expect(onEvent).toHaveBeenCalledWith({ type: 'dismissed', payload: { reason: 'host' } });
    expect(mockRemove).toHaveBeenCalledTimes(1);
  });

  it('多次 present 复用同一个 NativeEventEmitter 实例', async () => {
    const { WeSurvey } = await import('../index');
    const before = NativeEventEmitterMock.mock.calls.length;

    const first = await WeSurvey.present({ url: 'https://example.com/s2/1/abcd/' });
    capturedListener?.({ type: 'dismissed', payload: { reason: 'user' } });
    expect(first.isPresented).toBe(false);

    const second = await WeSurvey.present({ url: 'https://example.com/s2/2/efgh/' });
    expect(second.isPresented).toBe(true);
    expect(NativeEventEmitterMock.mock.calls.length - before).toBeLessThanOrEqual(1);
  });
});
