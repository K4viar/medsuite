import { afterEach, describe, expect, mock, test } from "bun:test";
import { downsampleTo16kPcm, PcmFrameAccumulator } from "./pcm-recorder";
import { keepScreenAwake } from "./wake-lock";

describe("PCM a 16 kHz", () => {
  test("converte 48 kHz para 16 kHz e limita a amplitude ao intervalo Int16", () => {
    const samples = new Float32Array(48_000);
    samples.set([2, 2, 2, -2, -2, -2, 0, 0.5, 1]);
    const pcm = downsampleTo16kPcm(samples, 48_000);

    expect(pcm).toHaveLength(16_000);
    expect(Array.from(pcm.slice(0, 4))).toEqual([32767, -32768, 16384, 0]);
  });

  test("mantém a duração com uma taxa de entrada fracionária em relação a 16 kHz", () => {
    const samples = new Float32Array(44_100).fill(-0.5);
    const pcm = downsampleTo16kPcm(samples, 44_100);

    expect(pcm).toHaveLength(16_000);
    expect(pcm.every((sample) => sample === -16384)).toBe(true);
  });
});

describe("quadros de PCM", () => {
  test.each([250, 320, 500])("agrupa blocos em quadros completos de %d ms", (duration) => {
    const sampleCount = duration * 16;
    const accumulator = new PcmFrameAccumulator(duration);
    const frames: Int16Array[] = [];
    const emit = (frame: Int16Array) => frames.push(frame);

    accumulator.push(new Int16Array(sampleCount - 1).fill(4), emit);
    expect(frames).toHaveLength(0);
    accumulator.push(new Int16Array(sampleCount + 3).fill(-3), emit);
    expect(frames.map((frame) => frame.length)).toEqual([sampleCount, sampleCount]);
    expect(frames[0]?.at(-2)).toBe(4);
    expect(frames[0]?.at(-1)).toBe(-3);
    expect(frames[1]?.every((sample) => sample === -3)).toBe(true);

    const last = accumulator.finishPaddedFrame();
    expect(last).toHaveLength(sampleCount);
    expect(Array.from(last?.slice(0, 3) ?? [])).toEqual([-3, -3, 0]);
    expect(last?.at(-1)).toBe(0);
    expect(accumulator.finishPaddedFrame()).toBeUndefined();
  });

  test.each([249, 250.5, 501])("recusa uma duração de quadro inválida de %d ms", (duration) => {
    expect(() => new PcmFrameAccumulator(duration)).toThrow(RangeError);
  });
});

class TestPage extends EventTarget {
  visibilityState: DocumentVisibilityState = "visible";

  makeVisible(visibilityState: DocumentVisibilityState) {
    this.visibilityState = visibilityState;
    this.dispatchEvent(new Event("visibilitychange"));
  }
}

class TestLock extends EventTarget implements WakeLockSentinel {
  readonly type = "screen";
  released = false;
  onrelease = null;
  release = mock(async () => {
    this.released = true;
    this.dispatchEvent(new Event("release"));
  });
}

function mockWakeLock(wakeLock?: WakeLock) {
  Object.defineProperty(navigator, "wakeLock", { value: wakeLock, configurable: true });
}

describe("tela ativa", () => {
  const original = Object.getOwnPropertyDescriptor(navigator, "wakeLock");

  afterEach(() => {
    if (original) Object.defineProperty(navigator, "wakeLock", original);
    else Reflect.deleteProperty(navigator, "wakeLock");
  });

  test("solicita, recupera ao voltar à aba e libera ao encerrar", async () => {
    const page = new TestPage();
    const firstLock = new TestLock();
    const secondLock = new TestLock();
    const request = mock(async () => firstLock).mockResolvedValueOnce(firstLock);
    request.mockResolvedValueOnce(secondLock);
    mockWakeLock({ request });
    const status = mock();
    const stop = keepScreenAwake(status, page);
    await Promise.resolve();
    expect(request).toHaveBeenCalledWith("screen");
    expect(status).toHaveBeenLastCalledWith("active");

    page.makeVisible("hidden");
    await firstLock.release();
    expect(status).toHaveBeenLastCalledWith("unavailable");
    expect(request).toHaveBeenCalledTimes(1);
    page.makeVisible("visible");
    await Promise.resolve();
    expect(request).toHaveBeenCalledTimes(2);
    expect(status).toHaveBeenLastCalledWith("active");

    stop();
    expect(secondLock.release).toHaveBeenCalledTimes(1);
    page.makeVisible("visible");
    expect(request).toHaveBeenCalledTimes(2);
  });

  test("libera uma solicitação que termina depois que a gravação foi encerrada", async () => {
    const pending = Promise.withResolvers<WakeLockSentinel>();
    mockWakeLock({ request: () => pending.promise });
    const status = mock();
    const stop = keepScreenAwake(status, new TestPage());
    stop();

    const lock = new TestLock();
    pending.resolve(lock);
    await Promise.resolve();
    expect(lock.release).toHaveBeenCalledTimes(1);
    expect(status).not.toHaveBeenCalled();
  });

  test("informa quando o navegador não oferece bloqueio de tela", () => {
    mockWakeLock();
    const status = mock();
    keepScreenAwake(status, new TestPage())();
    expect(status).toHaveBeenCalledWith("unavailable");
  });
});
