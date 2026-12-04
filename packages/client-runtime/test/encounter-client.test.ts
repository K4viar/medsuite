import { expect, test } from "bun:test";
import { createClinicalHttpClient, PrescriptionSafetyBlockedError } from "../src";
import { bindAudioSender } from "../src/realtime/pcm";

test("HTTP approval distinguishes a safety refusal from a stale chart and guards stale access responses", async () => {
  let epoch = 0;
  const pending = Promise.withResolvers<Response>();
  const client = createClinicalHttpClient("http://localhost", {
    accessEpoch: () => epoch,
    fetch: async () => (await pending.promise).clone(),
  });
  const attempt = client.approveRx("encounter", { proposalId: "proposal" });
  epoch++;
  pending.resolve(
    Response.json({ code: "PrescriptionSafetyBlockedError", error: "Bloqueada." }, { status: 409 }),
  );
  await expect(attempt).rejects.toMatchObject({ _tag: "TransportError", status: 409 });
  await expect(client.approveRx("encounter", { proposalId: "proposal" })).rejects.toBeInstanceOf(
    PrescriptionSafetyBlockedError,
  );

  const conflict = createClinicalHttpClient("http://localhost", {
    fetch: async () => Response.json({ error: "Revisão desatualizada." }, { status: 409 }),
  });
  await expect(conflict.approveRx("encounter", { proposalId: "proposal" })).rejects.toMatchObject({
    _tag: "TransportError",
    status: 409,
  });
  const invalid = createClinicalHttpClient("http://localhost", {
    fetch: async () => Response.json({ results: [] }),
  });
  await expect(invalid.listEncounterTranscripts("encounter")).rejects.toMatchObject({
    status: 502,
  });
  await expect(invalid.getAcousticUncertaintyAudio("encounter", "u_1")).rejects.toMatchObject({
    status: 502,
  });
  const audioResponse = Promise.withResolvers<Response>();
  const playback = createClinicalHttpClient("https://hub.example.invalid", {
    accessEpoch: () => epoch,
    fetch: async () => audioResponse.promise,
  }).getAcousticUncertaintyAudio("encounter", "u_1");
  epoch++;
  audioResponse.resolve(
    new Response(new Uint8Array(44), { headers: { "Content-Type": "audio/wav" } }),
  );
  await expect(playback).rejects.toMatchObject({ status: 409 });
});

test("PCM rejects overflow without consuming a sequence and rejects pending stop on disposal", async () => {
  const sent: Parameters<Parameters<typeof bindAudioSender>[0]["send"]>[0][] = [];
  const audio = bindAudioSender({
    connect() {},
    send: (message) => sent.push(message),
    interrupt() {},
  });
  const { sender } = audio;
  const start = sender.start();
  audio.online();
  const status = sender.getStatus();
  if (status.state !== "starting") throw new Error("Audio did not start");
  const streamId = status.streamId;
  audio.receive({ version: 1, type: "audio.ack", payload: { streamId, lastAckedSequence: -1 } });
  await start;
  audio.offline();
  await expect(sender.pushPcmChunk(new Uint8Array(7999))).rejects.toThrow("Tamanho");
  for (let index = 0; index < 120; index++) await sender.pushPcmChunk(new Uint8Array(8000));
  expect(sender.getStatus()).toMatchObject({ state: "resuming", queuedFrames: 120 });
  await expect(sender.pushPcmChunk(new Uint8Array(8000))).rejects.toThrow("Fila de áudio cheia");
  audio.online();
  expect(sent.at(-1)).toMatchObject({ type: "audio.resume", fromSequence: 0, streamId });
  audio.receive({ version: 1, type: "audio.ack", payload: { streamId, lastAckedSequence: -1 } });
  const first = sent.at(-1);
  if (!(first instanceof Uint8Array)) throw new Error("PCM replay missing");
  expect(first[0]).toBe(4);
  expect(new DataView(first.buffer, first.byteOffset).getUint32(37)).toBe(0);
  const stop = sender.stop();
  audio.reset(new Error("Conexão descartada."));
  await expect(stop).rejects.toThrow("Conexão descartada.");
  await expect(sender.stop()).rejects.toThrow("Conexão descartada.");
  expect(sender.getStatus()).toEqual({ state: "idle" });
});
