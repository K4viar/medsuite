import { Schema } from "effect";

const id = Schema.String.check(Schema.isMinLength(1));

export const PatientId = id.pipe(Schema.brand("PatientId"));
export type PatientId = Schema.Schema.Type<typeof PatientId>;

export const EncounterId = id.pipe(Schema.brand("EncounterId"));
export type EncounterId = Schema.Schema.Type<typeof EncounterId>;

export const ClinicianId = id.pipe(Schema.brand("ClinicianId"));
export type ClinicianId = Schema.Schema.Type<typeof ClinicianId>;

export const OrganizationId = id.pipe(Schema.brand("OrganizationId"));
export type OrganizationId = Schema.Schema.Type<typeof OrganizationId>;

export const FactId = id.pipe(Schema.brand("FactId"));
export type FactId = Schema.Schema.Type<typeof FactId>;

export const BlobId = id.pipe(Schema.brand("BlobId"));
export type BlobId = Schema.Schema.Type<typeof BlobId>;

export const CalculatorId = id.pipe(Schema.brand("CalculatorId"));
export type CalculatorId = Schema.Schema.Type<typeof CalculatorId>;

export const ProtocolId = id.pipe(Schema.brand("ProtocolId"));
export type ProtocolId = Schema.Schema.Type<typeof ProtocolId>;

export const ProposalId = id.pipe(Schema.brand("ProposalId"));
export type ProposalId = Schema.Schema.Type<typeof ProposalId>;

export const AudioStreamId = id.pipe(Schema.brand("AudioStreamId"));
export type AudioStreamId = Schema.Schema.Type<typeof AudioStreamId>;

export const TranscriptTurnId = id.pipe(Schema.brand("TranscriptTurnId"));
export type TranscriptTurnId = Schema.Schema.Type<typeof TranscriptTurnId>;

export const PrescriptionId = id.pipe(Schema.brand("PrescriptionId"));
export type PrescriptionId = Schema.Schema.Type<typeof PrescriptionId>;

export const DocumentId = id.pipe(Schema.brand("DocumentId"));
export type DocumentId = Schema.Schema.Type<typeof DocumentId>;

export const RevisionId = id.pipe(Schema.brand("RevisionId"));
export type RevisionId = Schema.Schema.Type<typeof RevisionId>;
