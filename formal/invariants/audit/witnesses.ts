import assert from "node:assert/strict";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const repo = process.argv[2];
if (!repo) throw Error("Pass the Pluma Health checkout as the first argument.");
const source = (path: string) => import(pathToFileURL(resolve(repo, path)).href);
const { createNativeHttpFixture } = await source("apps/server/bun-test/native-http-helpers.ts");
const { layoutDayAppointments } = await source("packages/shared/src/agenda-calendar.ts");
const { FactMerkleTree } = await source("packages/vault-store/src/merkle.ts");
const { latestPossibleCollection, mostRecentCreatinine } = await source(
  "packages/projections/src/longitudinal.ts",
);
const { updateTranscriptFeed, initialTranscriptFeed } = await source(
  "packages/client-runtime/src/realtime/transcripts.ts",
);
const { TranscriptInterim, TranscriptFinal } = await source(
  "packages/contracts/src/realtime/audio-stream.ts",
);
const { EncounterLabResult } = await source("packages/contracts/src/realtime/encounter-api.ts");
const result: Record<string, unknown> = {};
const api = await createNativeHttpFixture();
async function read(path: string, method = "GET", body?: unknown, expected = 200) {
  const response = await api.send(path, method, body);
  const value = await response.json();
  assert.equal(response.status, expected, JSON.stringify(value));
  return value;
}
function syntheticDocument(seed: number) {
  let digits = String(340000000 + seed);
  for (let length = 9; length <= 10; length++) {
    const sum = Array.from(digits).reduce((n, d, i) => n + Number(d) * (length + 1 - i), 0);
    digits += String(((sum * 10) % 11) % 10);
  }
  return digits;
}
try {
  const patient = await api.patient();
  const { consultation } = await read(
    "/api/consultations/start",
    "POST",
    { patientId: patient.id },
    201,
  );
  const encounter = "/api/consultations/" + consultation.id;
  async function checkDraft(kind: string) {
    const path = encounter + "/" + kind;
    const payload = (title: string, expectedRevision: number | null) =>
      kind === "draft"
        ? {
            expectedRevision,
            title,
            consultationDate: consultation.consultationDate,
            assessment: "",
            plan: "",
            reasonForEncounter: "",
            richTextContentJson: { type: "doc", content: [{ type: "paragraph" }] },
          }
        : { expectedRevision, payload: { title } };
    const first = (await read(path, "PATCH", payload("old draft", null))).draft;
    await read(path, "DELETE");
    const replacement = (await read(path, "PATCH", payload("replacement draft", null))).draft;
    const stale = (await read(path, "PATCH", payload("stale edit", first.revision))).draft;
    const persisted = (await read(path)).draft;
    const title = kind === "draft" ? persisted.title : persisted.payload.title;
    assert.deepEqual(
      [first.revision, replacement.revision, stale.revision, title],
      [1, 1, 2, "stale edit"],
    );
    result[kind] = {
      originalRevision: first.revision,
      replacementRevision: replacement.revision,
      staleSaveStatus: 200,
      storedRevision: stale.revision,
      storedTitle: title,
    };
  }

  await checkDraft("draft");
  await checkDraft("form-drafts/vitals");

  const earlier = "2024-04-20T12:00:00+02:00";
  const later = "2024-04-20T11:00:00Z";
  async function recordVitals(takenAt: string) {
    await read(
      "/api/vital-signs",
      "POST",
      { patientId: patient.id, takenAt, heartRateBpm: 75 },
      201,
    );
  }
  await recordVitals(earlier);
  await recordVitals(later);
  const vitals = (await read("/api/patients/" + patient.id + "/vital-signs")).vitalSigns;
  const times = vitals.map((v: { takenAt: string }) => new Date(v.takenAt).toISOString());
  assert.deepEqual(times, [new Date(earlier).toISOString(), new Date(later).toISOString()]);
  result.vitalsOrder = { returnedUtc: times, desiredNewestFirst: times.toReversed() };

  const command = {
    requestId: crypto.randomUUID(),
    patientName: "Synthetic appointment",
    startsAt: later,
    notes: "one",
  };
  const original = (await read("/api/appointments", "POST", command, 201)).appointment;
  await read("/api/appointments/" + original.id, "PATCH", { notes: "two" });
  const repeat = (await read("/api/appointments", "POST", command, 201)).appointment;
  assert.equal(original.id, repeat.id);
  assert.equal(repeat.notes, "two");
  const invalid = await read("/api/appointments?date=2024-99-99");
  assert.deepEqual(
    invalid.appointments.map((a: { id: string }) => a.id),
    [original.id],
  );
  result.createRetry = { first: original.notes, replay: repeat.notes, sameId: true };
  result.invalidAppointmentDate = {
    requested: "2024-99-99",
    status: 200,
    returned: invalid.appointments.map((a: { startsAt: string }) => a.startsAt),
  };

  const others = await Array.fromAsync([0, 1, 2, 3, 4], (i) => api.patient(syntheticDocument(i)));
  const { fullName, documentId, dateOfBirth, sexGender } = patient;
  await read("/api/patients/" + patient.id, "PATCH", {
    requestId: crypto.randomUUID(),
    expectedRevision: patient.revision,
    reason: "Synthetic correction",
    demographics: { fullName: fullName + " corrected", documentId, dateOfBirth, sexGender },
  });
  const { recentPatients } = await read("/api/dashboard");
  assert.equal(recentPatients.length, 5);
  assert.equal(
    recentPatients.some((p: { id: string }) => p.id === patient.id),
    true,
  );
  assert.equal(
    recentPatients.some((p: { id: string }) => p.id === others[0].id),
    false,
  );
  const creationOrder = [patient, ...others].map((p) => p.id);
  result.dashboard = {
    returnedCreationRanks: recentPatients.map(
      (p: { id: string }) => creationOrder.indexOf(p.id) + 1,
    ),
    fiveLatestRegistrations: [6, 5, 4, 3, 2],
    fiveLatestUpdates: [1, 6, 5, 4, 3],
  };

  const originalTZ = process.env.TZ;
  try {
    process.env.TZ = "UTC";
    const sample = [
      { startsAt: later, durationMinutes: 30 },
      { startsAt: earlier, durationMinutes: 30 },
    ];
    const layout = layoutDayAppointments(sample).timed;
    assert.deepEqual(
      layout.map((a: { columns: number }) => a.columns),
      [2, 2],
    );
    result.calendarLanes = {
      nonoverlappingUtcMinutes: [
        [600, 630],
        [660, 690],
      ],
      actualColumns: layout.map((a: { columns: number }) => a.columns),
    };
    const measurements = [
      { analyte: "creatinine", unit: "mg/dL", value: 1, measuredAt: "2024-04-20" },
      { analyte: "creatinine", unit: "mg/dL", value: 2, measuredAt: "2024-04-21T01:00:00Z" },
    ];
    const labs = measurements.map((m) =>
      EncounterLabResult.make({
        id: crypto.randomUUID(),
        patientId: patient.id,
        consultationId: null,
        ...m,
      }),
    );
    const latest = () =>
      mostRecentCreatinine(
        labs.toSorted((a, b) => latestPossibleCollection(a) - latestPossibleCollection(b)),
      )?.value ?? null;
    const utc = latest();
    process.env.TZ = "America/Sao_Paulo";
    const saoPaulo = latest();
    assert.deepEqual([utc, saoPaulo], [2, null]);
    result.labZone = { sameLabRows: measurements, utcLatest: utc, saoPauloLatest: saoPaulo };
  } finally {
    if (originalTZ === undefined) delete process.env.TZ;
    else process.env.TZ = originalTZ;
  }

  const common = {
    encounterId: "encounter",
    patientId: "patient",
    streamId: "stream",
    sequence: 0,
    text: "synthetic",
    speaker: "unknown",
    startedAtMs: 0,
  };
  const final = TranscriptFinal.make({
    ...common,
    kind: "final",
    turnId: "turn",
    endedAtMs: 250,
    recordedAt: later,
    diarizationReconciled: false,
  });
  const interim = TranscriptInterim.make({ ...common, kind: "interim", updatedAtMs: 100 });
  const feed = updateTranscriptFeed(updateTranscriptFeed(initialTranscriptFeed, final), interim);
  assert.deepEqual([Object.keys(feed.finals).length, Object.keys(feed.interims).length], [1, 1]);
  result.lateInterim = {
    finals: Object.keys(feed.finals).length,
    interims: Object.keys(feed.interims).length,
    sameStreamAndSequence: true,
  };

  const maximum = Number.MAX_SAFE_INTEGER;
  const hash = Buffer.alloc(32).toString("base64url");
  const tree = FactMerkleTree.fromFrontier(maximum, Array(53).fill(hash));
  tree.append(Buffer.alloc(32));
  const afterOne = tree.size;
  assert.throws(() => FactMerkleTree.fromFrontier(tree.size, tree.frontierHashes()));
  tree.append(Buffer.alloc(32));
  assert.equal(tree.size, afterOne);
  result.merkleBound = {
    initialSize: maximum,
    afterOne,
    afterTwo: tree.size,
    exportReimports: false,
  };
  console.log(JSON.stringify(result, null, 2));
} finally {
  await api.close();
}
