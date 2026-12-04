import { expect, setSystemTime, test } from "bun:test";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { MockLanguageModelV4 } from "ai/test";
import { Effect, Schema } from "effect";
import { SttProvider } from "@medsuite/contracts/ai/provider-config";
import type { CloudZdrProvider, LocalProvider } from "@medsuite/contracts/ai/provider-config";
import { ZdrPolicyViolationError } from "@medsuite/contracts/primitives/errors";
import type { NativeActor } from "@medsuite/contracts/native-patient";
import { makeNativeRuntime } from "../src/native-runtime";
import { AiSettingsService } from "../src/services/ai-settings";
import { EncounterAiService } from "../src/services/encounter-ai";
import { NativeClinicalService } from "../src/services/native-clinical";
import { NativePatientService } from "../src/services/native-patient";
import { VaultLifecycleService } from "../src/services/vault-lifecycle";

test("an active encounter sends new measurements to Cloud ZDR without patient identifiers", async () => {
  const directory = await mkdtemp(join(tmpdir(), "medsuite-encounter-ai-"));
  const provider = {
    kind: "cloud_zdr",
    providerId: "synthetic",
    baseUrl: "https://zdr.example.invalid/v1",
    model: "test",
    apiKeyRef: "test",
    zdrAllowlistId: "test",
    requireDeidentification: true,
  } satisfies CloudZdrProvider;
  const local = {
    kind: "local",
    baseUrl: "http://localhost:11434/v1",
    model: "test-local",
  } satisfies LocalProvider;
  const usage = {
    inputTokens: { total: 5, noCache: 5, cacheRead: undefined, cacheWrite: undefined },
    outputTokens: { total: 2, text: 2, reasoning: undefined },
  };
  let registeredPatientId = "";
  const deidentifier = new MockLanguageModelV4({
    doGenerate: async () => ({
      content: [
        {
          type: "text",
          text: JSON.stringify({
            entities: [
              { text: "Li", category: "name" },
              { text: registeredPatientId, category: "record_id" },
            ],
          }),
        },
      ],

      finishReason: { unified: "stop", raw: "stop" },
      usage,
      warnings: [],
    }),
  });
  const model = new MockLanguageModelV4({
    doGenerate: [[], ["outpatient:cardiologia-e-vascular"], ["fibrilacao-atrial-nao-valvar"]].map(
      (ids) => ({
        content: [{ type: "text", text: JSON.stringify({ ids }) }],
        finishReason: { unified: "stop", raw: "stop" },
        usage,
        warnings: [],
      }),
    ),
  });
  const runtime = makeNativeRuntime(join(directory, "clinic.pepvault"), {
    models: {
      allowlist: [
        {
          id: provider.zdrAllowlistId,
          providerId: provider.providerId,
          baseUrl: provider.baseUrl,
          models: [provider.model],
        },
      ],

      models: { deidentifier, score_router: model, rx_selector: model },
    },
  });
  const actor: NativeActor = {
    id: "synthetic-clinician",
    name: "Médica Sintética",
    role: "clinician",
  };
  try {
    setSystemTime(new Date(2030, 4, 19, 10, 0));
    const { encounterId, patientId, vitalId, proposal } = await runtime.runPromise(
      Effect.gen(function* () {
        const vault = yield* VaultLifecycleService;
        const patients = yield* NativePatientService;
        const clinical = yield* NativeClinicalService;
        const settings = yield* AiSettingsService;
        const ai = yield* EncounterAiService;
        yield* vault.create("SYNTHETIC_ENCOUNTER_AI_RECOVERY");
        expect(Schema.is(SttProvider)(provider)).toBe(false);
        for (const [input, message] of [
          [{ deidentifier: provider }, "A desidentificação exige um provedor local."],
          [
            { scribe: provider },
            "Cloud ZDR exige um modelo local de desidentificação configurado.",
          ],
        ] as const) {
          const error = yield* Effect.flip(settings.put(actor, input));
          expect(error).toBeInstanceOf(ZdrPolicyViolationError);
          expect(error).toMatchObject({ message });
        }
        expect(yield* settings.get(actor)).toEqual({});
        expect(model.doGenerateCalls).toHaveLength(0);
        const patient = yield* patients.register(actor, {
          requestId: crypto.randomUUID(),
          demographics: {
            fullName: "Li",
            dateOfBirth: "1950-01-01",
            sexGender: "male",
            documentId: "93541134780",
          },
        });
        registeredPatientId = patient.id;
        const encounter = yield* clinical.perform(actor, (repo) => {
          const opened = repo.encounters.start({ patientId: patient.id });
          return repo.encounters.update(opened.id, {
            expectedUpdatedAt: opened.updatedAt,
            clinicalReview: {
              pregnancy: "absent",
              unstableCreatinine: "absent",
              kidneyReplacementTherapy: "absent",
            },
            reasonForEncounter: `Li apresenta tosse. Referência interna: ${patient.id}.`,
          });
        });
        setSystemTime(new Date(2030, 4, 19, 10, 8));
        const vital = yield* clinical.perform(actor, (repo) =>
          repo.structured.createVitals({
            patientId: patient.id,
            consultationId: encounter.id,
            takenAt: new Date(2030, 4, 19, 10, 4).toISOString(),
            bloodPressure: encounter.id,
            heartRateBpm: 72,
            weightKg: 54,
            heightCm: 166,
            notes: "Texto livre dos sinais vitais não destinado ao provedor.",
          }),
        );
        yield* clinical.perform(actor, (repo) =>
          repo.structured.createVitals({
            patientId: patient.id,
            consultationId: encounter.id,
            takenAt: new Date(2030, 4, 19, 10, 10).toISOString(),
            heartRateBpm: 103,
          }),
        );
        const labId = crypto.randomUUID();
        yield* clinical.perform(actor, (repo) =>
          repo.context.save(
            "labResult",
            labId,
            {
              id: labId,
              patientId: patient.id,
              consultationId: encounter.id,
              measuredAt: new Date(2030, 4, 19, 10, 5).toISOString(),
              analyte: "creatinine",
              value: 1.1,
              unit: "mg/dL",
            },
            null,
            { reason: "Laboratório sintético" },
          ),
        );
        yield* settings.put(actor, {
          deidentifier: local,
          score_router: provider,
          rx_selector: provider,
        });
        yield* ai.proposeScores(actor, encounter.id);
        const [proposalLocal] = yield* ai.proposeRx(actor, encounter.id);
        return {
          encounterId: encounter.id,
          patientId: patient.id,
          vitalId: vital.id,
          proposal: proposalLocal,
        };
      }),
    );
    expect(model.doGenerateCalls).toHaveLength(3);
    expect(deidentifier.doGenerateCalls).toHaveLength(3);
    expect(proposal).toMatchObject({
      blocked: false,
      medications: [{ dcb: "apixabana", dose: { value: 2.5, unit: "mg" } }],
    });
    for (const { prompt } of model.doGenerateCalls) {
      const wire = prompt
        .flatMap((message) =>
          message.role === "user"
            ? message.content.flatMap((part) =>
                part.type === "text"
                  ? part.text.split("\n").filter((line) => !line.startsWith("Catálogo:"))
                  : [],
              )
            : [],
        )
        .join("\n");
      expect(wire).toContain("[PII_NAME_1] apresenta tosse");
      expect(wire).toContain("Referência interna: [PII_MRN_1]");
      expect(wire).toContain("FC: 72 bpm");
      expect(wire).toContain("Peso: 54 kg");
      expect(wire).toContain("Creatinina: 1.1 mg/dL");
      for (const privateValue of [
        patientId,
        encounterId,
        vitalId,
        "patientId",
        "consultationId",
        "takenAt",
        "Texto livre",
      ])
        expect(wire).not.toContain(privateValue);
    }
  } finally {
    setSystemTime();
    await runtime.dispose();
    await rm(directory, { recursive: true, force: true });
  }
}, 15_000);
