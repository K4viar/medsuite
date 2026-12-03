import { expect, test } from "bun:test";
import { makeClientRuntime, type VoiceCapturePlatform } from "../src";
import type { EncounterRealtimeClient } from "../src/realtime";

function audioClient(): Pick<EncounterRealtimeClient, "audio" | "updatePresence"> {
  return {
    audio: {
      start: async () => {},
      pushPcmChunk: async () => {},
      stop: async () => {},
      getStatus: () => ({ state: "idle" }),
    },
    updatePresence: () => {},
  };
}

function microphone() {
  let stopped = 0;
  const platform: VoiceCapturePlatform = {
    async openMicrophone() {
      return {
        start() {},
        async stop() {
          stopped++;
        },
      };
    },
  };
  return { platform, stopCount: () => stopped };
}

test("stopping a recording during connection releases an open microphone", async () => {
  const runtime = makeClientRuntime();
  const starting = Promise.withResolvers<void>();
  const connected = Promise.withResolvers<void>();
  const client = audioClient();
  client.audio.start = () => {
    starting.resolve();
    return connected.promise;
  };
  const mic = microphone();
  const capture = runtime.makeVoiceCapture(client, mic.platform);
  const started = capture.start();
  try {
    await starting.promise;
    await capture.stop();
    expect(mic.stopCount()).toBe(1);
  } finally {
    connected.resolve();
    await started;
    await runtime.dispose();
  }
  expect(mic.stopCount()).toBe(1);
});

test("disposing the client runtime releases its microphone", async () => {
  const runtime = makeClientRuntime();
  const mic = microphone();
  const capture = runtime.makeVoiceCapture(audioClient(), mic.platform);
  await capture.start();
  expect(runtime.atoms.get(capture.state).phase).toBe("recording");
  await runtime.dispose();
  await capture.dispose();
  expect(mic.stopCount()).toBe(1);
});
