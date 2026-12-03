import { hasUpdateFields, withFieldDefault } from "../schema";
import { Struct, Schema } from "effect";
import { idSchema, isoDateTimeSchema } from "../shared";

export const clinicalSummarySchema = Schema.Struct({
  patientId: idSchema,
  activeProblems: Schema.String,
  allergies: Schema.String,
  currentMedications: Schema.String,
  relevantHistory: Schema.String,
  importantNotes: Schema.String,
  updatedAt: isoDateTimeSchema,
}).mapFields(Struct.map(Schema.mutableKey));

const clinicalSummaryUpdate = Schema.Struct({
  expectedUpdatedAt: isoDateTimeSchema,
  activeProblems: Schema.optionalKey(Schema.String.check(Schema.isMaxLength(4000))),
  allergies: Schema.optionalKey(Schema.String.check(Schema.isMaxLength(4000))),
  currentMedications: Schema.optionalKey(Schema.String.check(Schema.isMaxLength(4000))),
  relevantHistory: Schema.optionalKey(Schema.String.check(Schema.isMaxLength(4000))),
  importantNotes: Schema.optionalKey(Schema.String.check(Schema.isMaxLength(4000))),
});
export const upsertClinicalSummaryInputSchema = clinicalSummaryUpdate.check(
  Schema.makeFilter(
    (value) => hasUpdateFields(clinicalSummaryUpdate.fields, value, "expectedUpdatedAt"),
    { message: "Informe ao menos um campo para atualizar" },
  ),
);

export const clinicalSummaryOutputSchema = Schema.Struct({
  clinicalSummary: clinicalSummarySchema,
}).mapFields(Struct.map(Schema.mutableKey));

const respiratoryRateBpm = Schema.NullOr(
  Schema.Finite.check(
    Schema.isInt(),
    Schema.isGreaterThanOrEqualTo(4),
    Schema.isLessThanOrEqualTo(120),
  ),
);

export const vitalSignsSchema = Schema.Struct({
  id: idSchema,
  patientId: idSchema,
  consultationId: Schema.NullOr(idSchema),
  takenAt: isoDateTimeSchema,
  bloodPressure: Schema.String,
  heartRateBpm: Schema.NullOr(Schema.Finite.check(Schema.isInt(), Schema.isGreaterThan(0))),
  respiratoryRateBpm: Schema.optional(respiratoryRateBpm),
  weightKg: Schema.NullOr(Schema.Finite.check(Schema.isGreaterThan(0))),
  heightCm: Schema.NullOr(Schema.Finite.check(Schema.isGreaterThan(0))),
  bmi: Schema.NullOr(Schema.Finite.check(Schema.isGreaterThan(0))),
  temperatureC: Schema.NullOr(Schema.Finite.check(Schema.isGreaterThan(0))),
  oxygenSaturationPercent: Schema.NullOr(
    Schema.Finite.check(Schema.isGreaterThan(0), Schema.isLessThanOrEqualTo(100)),
  ),
  notes: Schema.String,
  createdAt: isoDateTimeSchema,
}).mapFields(Struct.map(Schema.mutableKey));

export const createVitalSignsInputSchema = Schema.Struct({
  expectedDraftRevision: Schema.optional(Schema.NullOr(idSchema)),
  requestId: Schema.optional(idSchema),
  patientId: idSchema,
  consultationId: withFieldDefault(Schema.NullOr(idSchema), () => null),
  takenAt: Schema.optional(isoDateTimeSchema),
  bloodPressure: withFieldDefault(Schema.String.check(Schema.isMaxLength(40)), () => ""),
  heartRateBpm: withFieldDefault(
    Schema.NullOr(Schema.Finite.check(Schema.isInt(), Schema.isGreaterThan(0))),
    () => null,
  ),
  respiratoryRateBpm: withFieldDefault(respiratoryRateBpm, () => null),
  weightKg: withFieldDefault(
    Schema.NullOr(Schema.Finite.check(Schema.isGreaterThan(0))),
    () => null,
  ),
  heightCm: withFieldDefault(
    Schema.NullOr(Schema.Finite.check(Schema.isGreaterThan(0))),
    () => null,
  ),
  temperatureC: withFieldDefault(
    Schema.NullOr(Schema.Finite.check(Schema.isGreaterThan(0))),
    () => null,
  ),
  oxygenSaturationPercent: withFieldDefault(
    Schema.NullOr(Schema.Finite.check(Schema.isGreaterThan(0), Schema.isLessThanOrEqualTo(100))),
    () => null,
  ),
  notes: withFieldDefault(Schema.String.check(Schema.isMaxLength(1000)), () => ""),
}).mapFields(Struct.map(Schema.mutableKey));

export const vitalSignsListOutputSchema = Schema.Struct({
  vitalSigns: Schema.Array(vitalSignsSchema).pipe(Schema.mutable),
}).mapFields(Struct.map(Schema.mutableKey));

export const vitalSignsOutputSchema = Schema.Struct({
  vitalSigns: vitalSignsSchema,
}).mapFields(Struct.map(Schema.mutableKey));

export const consultationTemplateSchema = Schema.Struct({
  id: idSchema,
  title: Schema.String,
  contentJson: Schema.Record(Schema.String, Schema.Unknown),
  createdAt: isoDateTimeSchema,
}).mapFields(Struct.map(Schema.mutableKey));

export const consultationTemplateListOutputSchema = Schema.Struct({
  templates: Schema.Array(consultationTemplateSchema).pipe(Schema.mutable),
}).mapFields(Struct.map(Schema.mutableKey));

export type ClinicalSummary = Schema.Schema.Type<typeof clinicalSummarySchema>;
export type UpsertClinicalSummaryInput = Schema.Schema.Type<
  typeof upsertClinicalSummaryInputSchema
>;
export type VitalSigns = Schema.Schema.Type<typeof vitalSignsSchema>;
export type CreateVitalSignsInput = Omit<
  Schema.Schema.Type<typeof createVitalSignsInputSchema>,
  "respiratoryRateBpm"
> &
  Pick<typeof createVitalSignsInputSchema.Encoded, "respiratoryRateBpm">;
export type ConsultationTemplate = Schema.Schema.Type<typeof consultationTemplateSchema>;
