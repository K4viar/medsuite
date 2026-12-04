import { strict as assert } from "node:assert";
import { readdirSync, statSync } from "node:fs";
import { dirname, join } from "node:path";
import {
  ClinicalRecordKindSchema,
  type ClinicalRecordKind,
} from "../../packages/clinical-facts/src/record";
import { readNativeJobs } from "../../packages/projections/src/jobs";
import { readNativePairings } from "../../packages/projections/src/pairing";
import { listClinicalRecordsIncludingDeleted } from "../../packages/projections/src/record";
import type { Vault } from "../../packages/vault-store/src";
import type { ChaoticClinicManifest } from "./contract";
import { validateStressMedia } from "./stress-media";

const minimumPerPatient: Partial<Record<ClinicalRecordKind, number>> = {
  consultation: 2,
  appointment: 2,
  vitalSigns: 2,
  clinicalSummary: 1,
  patientExtended: 1,
  labResult: 2,
  prescription: 2,
  examRequest: 1,
  medicalCertificate: 1,
  patientSafety: 1,
  patientDocument: 2,
  encounterDocument: 1,
  acceptedScore: 1,
  transcriptFinal: 2,
};

export function inspectStressClinic(vault: Vault, manifest: ChaoticClinicManifest) {
  const patients = new Set(manifest.patients.map((patient) => patient.id));
  assert.deepEqual(new Set(vault.findExact("projection-kind/v1", "patient")), patients);
  const encounters = new Map(
    manifest.patients.flatMap(({ id, encounterIds }) =>
      [...encounterIds.active, ...encounterIds.completed].map(
        (encounter) => [encounter, id] as const,
      ),
    ),
  );
  const records: Record<string, number> = {};
  const minimumCounts: Record<string, number> = {};
  const seenVisits = new Set<string>();
  const audioIds = new Set<string>();
  for (const kind of ClinicalRecordKindSchema.literals) {
    const rows = listClinicalRecordsIncludingDeleted(vault, kind);
    assert(rows.length > 0, "Família de dados ausente: " + kind);
    records[kind] = rows.length;
    const counts = new Map<string, number>();
    for (const { entity, entityId, deleted } of rows) {
      if ("patientId" in entity && entity.patientId) {
        assert(patients.has(entity.patientId), "Paciente ausente em " + kind);
        const visit =
          "encounterId" in entity
            ? entity.encounterId
            : "consultationId" in entity
              ? entity.consultationId
              : null;
        if (visit)
          assert.equal(
            encounters.get(visit),
            entity.patientId,
            "Vínculo de consulta divergente em " + kind,
          );
        if (kind === "consultation") {
          assert.equal(encounters.get(entityId), entity.patientId);
          seenVisits.add(entityId);
        }
        if (!deleted) counts.set(entity.patientId, (counts.get(entity.patientId) ?? 0) + 1);
      }
      if ("audioBlobId" in entity && entity.audioBlobId) audioIds.add(entity.audioBlobId);
    }
    const required = minimumPerPatient[kind];
    if (required !== undefined) {
      const minimum = Math.min(...Array.from(patients, (id) => counts.get(id) ?? 0));
      assert(minimum >= required, "Histórico incompleto: " + kind);
      minimumCounts[kind] = minimum;
    }
  }
  assert.deepEqual(seenVisits, new Set(encounters.keys()));
  assert(audioIds.size > 0);
  for (const index of [0, 1, 50, manifest.patients.length - 1])
    validateStressMedia(vault, manifest, index);
  const directory = dirname(manifest.vaultPath);
  const audioFiles = readdirSync(directory).filter((file) => file.endsWith(".audio"));
  assert.equal(audioFiles.length, audioIds.size);
  const jobs = readNativeJobs(vault);
  const pairings = readNativePairings(vault);
  assert(jobs.length > 0 && pairings.some((p) => p.token.revokedAt));
  return {
    patients: patients.size,
    encounters: encounters.size,
    records,
    minimumPerPatient: minimumCounts,
    jobs: jobs.length,
    pairings: pairings.length,
    audioFiles: audioFiles.length,
    encryptedAudioBytes: audioFiles.reduce(
      (sum, name) => sum + statSync(join(directory, name)).size,
      0,
    ),
  };
}
