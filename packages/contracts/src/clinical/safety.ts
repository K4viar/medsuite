import { hasUpdateFields } from "../schema";
import { withFieldDefault } from "../schema";
import { Struct, Schema } from "effect";
import { idSchema, isoDateTimeSchema, localDateSchema } from "../shared";

const patientSafetyCategorySchema = Schema.Literals(["problem", "allergy", "medication", "alert"]);
const patientSafetyStatusSchema = Schema.Literals(["active", "inactive", "resolved"]);

export const patientSafetyEntrySchema = Schema.Struct({
  id: idSchema,
  patientId: idSchema,
  category: patientSafetyCategorySchema,
  label: Schema.String,
  details: Schema.String,
  status: patientSafetyStatusSchema,
  onsetDate: Schema.NullOr(localDateSchema),
  resolvedAt: Schema.NullOr(isoDateTimeSchema),
  createdByUserId: Schema.NullOr(Schema.String),
  updatedByUserId: Schema.NullOr(Schema.String),
  createdAt: isoDateTimeSchema,
  updatedAt: isoDateTimeSchema,
}).mapFields(Struct.map(Schema.mutableKey));

export const createPatientSafetyEntryInputSchema = Schema.Struct({
  requestId: Schema.optional(idSchema),
  patientId: idSchema,
  category: patientSafetyCategorySchema,
  label: Schema.String.check(Schema.isMinLength(1), Schema.isMaxLength(200)),
  details: withFieldDefault(Schema.String.check(Schema.isMaxLength(2000)), () => ""),
  status: withFieldDefault(patientSafetyStatusSchema, () => "active" as const),
  onsetDate: Schema.optional(Schema.NullOr(localDateSchema)),
}).mapFields(Struct.map(Schema.mutableKey));

const safetyUpdate = Schema.Struct({
  category: Schema.optional(patientSafetyCategorySchema),
  label: Schema.optional(Schema.String.check(Schema.isMinLength(1), Schema.isMaxLength(200))),
  details: Schema.optional(Schema.String.check(Schema.isMaxLength(2000))),
  status: Schema.optional(patientSafetyStatusSchema),
  statusChangeReason: Schema.optional(
    Schema.Trim.check(Schema.isMinLength(5), Schema.isMaxLength(1000)),
  ),
  onsetDate: Schema.optional(Schema.NullOr(localDateSchema)),
}).mapFields(Struct.map(Schema.mutableKey));
export const updatePatientSafetyEntryInputSchema = safetyUpdate.check(
  Schema.makeFilter((value) => hasUpdateFields(safetyUpdate.fields, value), {
    message: "Informe ao menos uma alteração",
  }),
);

export const patientSafetyListOutputSchema = Schema.Struct({
  entries: Schema.Array(patientSafetyEntrySchema).pipe(Schema.mutable),
}).mapFields(Struct.map(Schema.mutableKey));

export const patientSafetyEntryOutputSchema = Schema.Struct({
  entry: patientSafetyEntrySchema,
}).mapFields(Struct.map(Schema.mutableKey));

export type PatientSafetyCategory = Schema.Schema.Type<typeof patientSafetyCategorySchema>;
export type PatientSafetyStatus = Schema.Schema.Type<typeof patientSafetyStatusSchema>;
export type PatientSafetyEntry = Schema.Schema.Type<typeof patientSafetyEntrySchema>;
export type CreatePatientSafetyEntryInput = Schema.Schema.Type<
  typeof createPatientSafetyEntryInputSchema
>;
export type UpdatePatientSafetyEntryInput = Schema.Schema.Type<
  typeof updatePatientSafetyEntryInputSchema
>;
