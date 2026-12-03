import { Schema } from "effect";
import { acousticProposalReviewFields, pendingAudioReview } from "../realtime/acoustic-review";
import { EncounterId, PatientId, ProposalId, ProtocolId } from "../primitives/ids";
import { EngineStamp, EvidenceRef } from "../primitives/provenance";
import { NonEmptyString } from "../schema";
import { isoDateTimeSchema } from "../shared";
import { MedicationDose } from "./protocol";

export const SafetyAlertSeverity = Schema.Literals(["info", "warning", "blocking"]);
export type SafetyAlertSeverity = Schema.Schema.Type<typeof SafetyAlertSeverity>;

export const SafetyAlert = Schema.Struct({
  code: NonEmptyString,
  severity: SafetyAlertSeverity,
  message: NonEmptyString,
  evidence: Schema.optional(EvidenceRef),
  reference: Schema.optional(NonEmptyString),
});
export type SafetyAlert = Schema.Schema.Type<typeof SafetyAlert>;

export const ProposedMedicationItem = Schema.Struct({
  pendingReview: pendingAudioReview,
  dcb: NonEmptyString,
  renameSus: Schema.Boolean,
  conditional: Schema.optional(Schema.Boolean),
  dose: MedicationDose,
  route: NonEmptyString,
  frequency: NonEmptyString,
  duration: NonEmptyString,
  instructions: Schema.optional(NonEmptyString),
});
export type ProposedMedicationItem = Schema.Schema.Type<typeof ProposedMedicationItem>;

export const PrescriptionProposal = Schema.Struct({
  ...acousticProposalReviewFields,
  proposalId: ProposalId,
  encounterId: EncounterId,
  patientId: PatientId,
  protocolId: ProtocolId,
  medications: Schema.Array(ProposedMedicationItem),
  alerts: Schema.Array(SafetyAlert),
  blocked: Schema.Boolean,
  approvalRequired: Schema.Literal(true),
  engineStamp: EngineStamp,
  createdAt: isoDateTimeSchema,
}).check(
  Schema.makeFilter(
    ({ alerts, blocked }) => blocked || alerts.every(({ severity }) => severity !== "blocking"),
    {
      message: "Alertas bloqueantes exigem uma proposta bloqueada.",
    },
  ),
);
export type PrescriptionProposal = Schema.Schema.Type<typeof PrescriptionProposal>;
