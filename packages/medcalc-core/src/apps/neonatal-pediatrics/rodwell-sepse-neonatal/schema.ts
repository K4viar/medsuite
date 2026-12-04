import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const rodwellTotalNeutrophilCountSchema = Schema.Literals([
  "normal",
  "abnormal",
  "no-mature",
]);

export const rodwellSepsisInputSchema = Schema.Struct({
  hasAbnormalTotalLeukocyteCount: Schema.Boolean,
  totalNeutrophilCount: rodwellTotalNeutrophilCountSchema,
  hasElevatedImmatureNeutrophilCount: Schema.Boolean,
  hasElevatedImmatureToTotalRatio: Schema.Boolean,
  hasImmatureToMatureRatioAtLeastPoint3: Schema.Boolean,
  hasPlateletsAtMost150000: Schema.Boolean,
  hasDegenerativeNeutrophilChanges: Schema.Boolean,
});

export const rodwellSepsisBandSchema = Schema.Literals(["low", "moderate", "high"]);

export const rodwellSepsisResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(8)),
    band: rodwellSepsisBandSchema,
  }),
);

export type RodwellSepsisInput = typeof rodwellSepsisInputSchema.Type;
export type RodwellTotalNeutrophilCount = typeof rodwellTotalNeutrophilCountSchema.Type;
export type RodwellSepsisBand = typeof rodwellSepsisBandSchema.Type;
export type RodwellSepsisResult = typeof rodwellSepsisResultSchema.Type;
