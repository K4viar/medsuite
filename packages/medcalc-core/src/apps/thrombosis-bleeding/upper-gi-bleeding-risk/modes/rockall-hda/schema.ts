import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

const rockallBaseInputSchema = Schema.Struct({
  isAdult: Schema.Literal(true),
  age: Schema.Literals(["under-60", "60-79", "80-plus"]),
  shock: Schema.Literals(["none", "tachycardia", "hypotension"]),
  comorbidity: Schema.Literals(["none", "cardiac-or-major", "renal-liver-metastatic"]),
});

export const rockallPreEndoscopyInputSchema = rockallBaseInputSchema.pipe(
  Schema.fieldsAssign({
    phase: Schema.Literal("pre-endoscopy"),
  }),
);

export const rockallCompleteInputSchema = rockallBaseInputSchema.pipe(
  Schema.fieldsAssign({
    phase: Schema.Literal("complete"),
    diagnosis: Schema.Literals(["mallory-no-lesion", "other", "upper-gi-malignancy"]),
    stigmata: Schema.Literals(["none-dark-spot", "major"]),
  }),
);

export const rockallInputSchema = Schema.Union([
  rockallPreEndoscopyInputSchema,
  rockallCompleteInputSchema,
]).annotate({ formDiscriminator: "phase" });

export type RockallInput = typeof rockallInputSchema.Type;
export type RockallCompleteInput = typeof rockallCompleteInputSchema.Type;

export const rockallRiskBandSchema = Schema.Literals([
  "not-classified",
  "low",
  "intermediate",
  "high",
]);

export const rockallResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    phase: Schema.Literals(["pre-endoscopy", "complete"]),
    preEndoscopyScore: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(7)),
    completeScore: Schema.optional(
      Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(11)),
    ),
    riskBand: rockallRiskBandSchema,
  }),
);

export type RockallRiskBand = typeof rockallRiskBandSchema.Type;
export type RockallResult = typeof rockallResultSchema.Type;
