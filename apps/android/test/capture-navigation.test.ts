import { expect, test } from "bun:test";

await import("./native-modules");

const { makeHub } = await import("../src/hub");

test("Android keeps capture open until finalization succeeds and executes one requested exit", async () => {
  const hub = makeHub("https://synthetic.example.invalid", true);
  let stopped = Promise.withResolvers<void>();
  const voice = hub.makeVoiceCapture(
    {
      updatePresence() {},
      audio: {
        async start() {},
        async pushPcmChunk() {},
        stop: () => stopped.promise,
        getStatus: () => ({ state: "idle" }),
      },
    },
    {
      async openMicrophone() {
        return { start() {}, async stop() {} };
      },
    },
  );
  const exits: string[] = [];
  try {
    await voice.start();
    const first = hub.afterCapture(() => exits.push("back"));
    const failure = new Error("Encerramento sem confirmação.");
    await Promise.resolve();
    expect(exits).toEqual([]);
    stopped.reject(failure);
    await first;
    expect(exits).toEqual([]);
    expect(hub.atoms.get(voice.state)).toMatchObject({ phase: "idle", error: failure.message });

    stopped = Promise.withResolvers<void>();
    await voice.start();
    const stopping = voice.stop();
    const retry = hub.afterCapture(() => exits.push("back"));
    void hub.afterCapture(() => exits.push("other"));
    expect(exits).toEqual([]);
    stopped.resolve();
    await Promise.all([retry, stopping]);
    expect(exits).toEqual(["back"]);
  } finally {
    await voice.dispose();
    hub.dispose();
  }
});
