import { Schema, Struct } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

const optionalLabValue = Schema.optional(Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)));

export const urineKetoneSchema = Schema.Literals([
  "negative",
  "trace",
  "small",
  "moderate",
  "large",
]);

export const acidBaseLaboratorySchema = Schema.Struct({
  isAdult: Schema.optional(Schema.Boolean),
  sodium: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(80)).check(Schema.isLessThanOrEqualTo(200)),
  ),
  glucose: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(2000)),
  ),
  bun: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(300)),
  ),
  chloride: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(Schema.isLessThanOrEqualTo(160)),
  ),
  bicarbonate: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(Schema.isLessThanOrEqualTo(60)),
  ),
  albumin: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(8)),
  ),
  totalCalcium: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(20)),
  ),
  weightKg: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(Schema.isLessThanOrEqualTo(350)),
  ),
  totalBodyWater: Schema.optional(
    Schema.Literals(["adult-male", "adult-female", "older-male", "older-female"]),
  ),
  targetSodium: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(140)).check(Schema.isLessThanOrEqualTo(150)),
  ),
  serumCreatinine: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(Schema.isLessThanOrEqualTo(30)),
  ),
  urineCreatinine: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(Schema.isLessThanOrEqualTo(1000)),
  ),
  urineSodium: optionalLabValue,
  serumUrea: optionalLabValue,
  urineUrea: optionalLabValue,
  ph: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(6.5)).check(Schema.isLessThanOrEqualTo(7.8)),
  ),
  betaHydroxybutyrate: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(50)),
  ),
  urineKetones: Schema.optional(urineKetoneSchema),
  knownDiabetes: Schema.optional(Schema.Boolean),
});

export type AcidBaseLaboratoryInput = typeof acidBaseLaboratorySchema.Type;
export type UrineKetones = typeof urineKetoneSchema.Type;

export const acidBaseModeSchema = Schema.Literals([
  "correctedSodiumKatz",
  "correctedSodiumHillier",
  "serumOsmolality",
  "effectiveOsmolality",
  "anionGap",
  "albuminCorrectedAnionGap",
  "deltaRatio",
  "deltaGap",
  "albuminCorrectedCalcium",
  "freeWaterDeficit",
  "fractionalExcretionSodium",
  "fractionalExcretionUrea",
  "dka",
  "hhs",
]);
export type AcidBaseMode = typeof acidBaseModeSchema.Type;

export const acidBaseElectrolytesInputSchema = Schema.Union([
  acidBaseLaboratorySchema
    .mapFields(Struct.pick(["sodium", "glucose"]))
    .mapFields(Struct.map(Schema.required))
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("correctedSodiumKatz") })),
  acidBaseLaboratorySchema
    .mapFields(Struct.pick(["sodium", "glucose"]))
    .mapFields(Struct.map(Schema.required))
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("correctedSodiumHillier") })),
  acidBaseLaboratorySchema
    .mapFields(Struct.pick(["sodium", "glucose", "bun"]))
    .mapFields(Struct.map(Schema.required))
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("serumOsmolality") })),
  acidBaseLaboratorySchema
    .mapFields(Struct.pick(["sodium", "glucose"]))
    .mapFields(Struct.map(Schema.required))
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("effectiveOsmolality") })),
  acidBaseLaboratorySchema
    .mapFields(Struct.pick(["sodium", "chloride", "bicarbonate"]))
    .mapFields(Struct.map(Schema.required))
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("anionGap") })),
  acidBaseLaboratorySchema
    .mapFields(Struct.pick(["sodium", "chloride", "bicarbonate", "albumin"]))
    .mapFields(Struct.map(Schema.required))
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("albuminCorrectedAnionGap") })),
  acidBaseLaboratorySchema
    .mapFields(Struct.pick(["sodium", "chloride", "bicarbonate", "albumin"]))
    .mapFields(Struct.mapPick(["sodium", "chloride", "bicarbonate"], Schema.required))
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("deltaRatio") })),
  acidBaseLaboratorySchema
    .mapFields(Struct.pick(["sodium", "chloride", "bicarbonate", "albumin"]))
    .mapFields(Struct.mapPick(["sodium", "chloride", "bicarbonate"], Schema.required))
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("deltaGap") })),
  acidBaseLaboratorySchema
    .mapFields(Struct.pick(["totalCalcium", "albumin"]))
    .mapFields(Struct.map(Schema.required))
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("albuminCorrectedCalcium") })),
  acidBaseLaboratorySchema
    .mapFields(Struct.pick(["isAdult", "sodium", "weightKg", "totalBodyWater", "targetSodium"]))
    .mapFields(Struct.map(Schema.required))
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("freeWaterDeficit") })),
  acidBaseLaboratorySchema
    .mapFields(Struct.pick(["sodium", "serumCreatinine", "urineSodium", "urineCreatinine"]))
    .mapFields(Struct.map(Schema.required))
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("fractionalExcretionSodium") })),
  acidBaseLaboratorySchema
    .mapFields(Struct.pick(["serumUrea", "serumCreatinine", "urineUrea", "urineCreatinine"]))
    .mapFields(Struct.map(Schema.required))
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("fractionalExcretionUrea") })),
  acidBaseLaboratorySchema
    .mapFields(
      Struct.pick([
        "isAdult",
        "glucose",
        "knownDiabetes",
        "betaHydroxybutyrate",
        "urineKetones",
        "ph",
        "bicarbonate",
      ]),
    )
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("dka") })),
  acidBaseLaboratorySchema
    .mapFields(
      Struct.pick([
        "isAdult",
        "sodium",
        "glucose",
        "bun",
        "betaHydroxybutyrate",
        "urineKetones",
        "ph",
        "bicarbonate",
      ]),
    )
    .pipe(Schema.fieldsAssign({ mode: Schema.Literal("hhs") })),
]).annotate({ formDiscriminator: "mode" });
export type AcidBaseElectrolytesInput = typeof acidBaseElectrolytesInputSchema.Type;

export const calculatedValueSchema = Schema.Struct({
  value: Schema.Finite,
  unit: Schema.String,
  label: Schema.String,
});

export const crisisAssessmentSchema = Schema.Struct({
  status: Schema.Literals(["criteria-met", "criteria-not-met", "incomplete", "not-applicable"]),
  missing: Schema.Array(Schema.String),
  criteria: Schema.Record(Schema.String, Schema.NullOr(Schema.Boolean)),
});

export const acidBaseElectrolytesRawResultSchema = Schema.Struct({
  mode: acidBaseModeSchema,
  calculation: Schema.NullOr(calculatedValueSchema),
  rawValue: Schema.NullOr(Schema.Finite),
  crisis: Schema.NullOr(crisisAssessmentSchema),
});
export type CalculatedValue = typeof calculatedValueSchema.Type;
export type CrisisAssessment = typeof crisisAssessmentSchema.Type;
export type AcidBaseElectrolytesRawResult = typeof acidBaseElectrolytesRawResultSchema.Type;
export const acidBaseElectrolytesResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign(acidBaseElectrolytesRawResultSchema.fields),
);
export type AcidBaseElectrolytesResult = typeof acidBaseElectrolytesResultSchema.Type;
