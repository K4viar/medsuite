import { withFieldDefault } from "../schema";
import { Struct, Schema } from "effect";
import { idSchema, isoDateTimeSchema } from "../shared";

export const patientDocumentFileFormats = {
  "application/pdf": [],
  "image/gif": [],
  "image/jpeg": [],
  "image/png": [],
  "image/webp": [],
  "text/csv": [".csv"],
  "text/plain": [".txt"],
} as const;

export const maxPatientDocumentBytes = 10 * 1024 * 1024;

const uploadDocumentTypeSchema = Schema.Literals([
  "exam_result",
  "report",
  "image",
  "pdf",
  "other",
  "recording_consent",
]);

const patientDocumentTypeSchema = Schema.Union([
  uploadDocumentTypeSchema,
  Schema.Literal("consultation_audio"),
]);
export const ArchiveAudioFormat = Schema.Literals([
  "opus-12",
  "opus-16",
  "opus-24",
  "opus-32",
  "opus-64",
  "flac",
  "pcm",
]);
export type ArchiveAudioFormat = typeof ArchiveAudioFormat.Type;
export const AudioArchiveRequest = Schema.Struct({
  consentDocumentId: idSchema,
  format: ArchiveAudioFormat,
  attested: Schema.Literal(true),
});
export type AudioArchiveRequest = typeof AudioArchiveRequest.Type;
const AudioArchiveMetadata = Schema.Struct({
  ...AudioArchiveRequest.fields,
  policyVersion: Schema.Literal(1),
  attestedAt: isoDateTimeSchema,
  streamId: idSchema,
  pcmBytes: Schema.Int.check(Schema.isGreaterThan(0)),
  pcmSha256: Schema.String.check(Schema.isPattern(/^[A-Za-z0-9_-]{43}$/u)),
  archiveSha256: Schema.String.check(Schema.isPattern(/^[A-Za-z0-9_-]{43}$/u)),
  retention: Schema.Literal("indefinite"),
});

export const patientDocumentSchema = Schema.Struct({
  id: idSchema,
  patientId: idSchema,
  consultationId: Schema.NullOr(idSchema),
  documentType: patientDocumentTypeSchema,
  audioArchive: Schema.optionalKey(AudioArchiveMetadata),
  title: Schema.String,
  fileName: Schema.String,
  mimeType: Schema.String,
  sizeBytes: Schema.Finite.check(Schema.isInt(), Schema.isGreaterThanOrEqualTo(0)),
  contentBase64: Schema.String,
  resultText: Schema.String,
  notes: Schema.String,
  createdByUserId: Schema.String,
  createdAt: isoDateTimeSchema,
  updatedAt: isoDateTimeSchema,
}).mapFields(Struct.map(Schema.mutableKey));

export const createPatientDocumentInputSchema = Schema.Struct({
  requestId: Schema.optional(idSchema),
  patientId: idSchema,
  consultationId: Schema.optional(Schema.NullOr(idSchema)),
  documentType: withFieldDefault(uploadDocumentTypeSchema, () => "other" as const),
  title: Schema.String.check(Schema.isMinLength(1), Schema.isMaxLength(200)),
  fileName: Schema.String.check(Schema.isMinLength(1), Schema.isMaxLength(240)),
  mimeType: Schema.String.check(Schema.isMinLength(1), Schema.isMaxLength(120)),
  sizeBytes: Schema.Finite.check(
    Schema.isInt(),
    Schema.isGreaterThanOrEqualTo(1),
    Schema.isLessThanOrEqualTo(maxPatientDocumentBytes),
  ),
  contentBase64: Schema.String.check(Schema.isMinLength(1), Schema.isMaxLength(14 * 1024 * 1024)),
  resultText: withFieldDefault(Schema.String.check(Schema.isMaxLength(8000)), () => ""),
  notes: withFieldDefault(Schema.String.check(Schema.isMaxLength(4000)), () => ""),
}).mapFields(Struct.map(Schema.mutableKey));

export const patientDocumentListQuerySchema = Schema.Struct({
  patientId: idSchema,
}).mapFields(Struct.map(Schema.mutableKey));

export const patientDocumentOutputSchema = Schema.Struct({
  patientDocument: patientDocumentSchema,
}).mapFields(Struct.map(Schema.mutableKey));

export const patientDocumentListOutputSchema = Schema.Struct({
  patientDocuments: Schema.Array(patientDocumentSchema).pipe(Schema.mutable),
}).mapFields(Struct.map(Schema.mutableKey));

export type PatientDocument = Schema.Schema.Type<typeof patientDocumentSchema>;
export type CreatePatientDocumentInput = Schema.Schema.Type<
  typeof createPatientDocumentInputSchema
>;
