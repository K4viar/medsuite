import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const aspectsExtentBandSchema = Schema.Literals(["limited", "intermediate", "extensive"]);

export const aspectsInputSchema = Schema.Struct({
  hasCaudateChange: Schema.Boolean,
  hasLentiformChange: Schema.Boolean,
  hasInternalCapsuleChange: Schema.Boolean,
  hasInsulaChange: Schema.Boolean,
  hasM1Change: Schema.Boolean,
  hasM2Change: Schema.Boolean,
  hasM3Change: Schema.Boolean,
  hasM4Change: Schema.Boolean,
  hasM5Change: Schema.Boolean,
  hasM6Change: Schema.Boolean,
});

export const aspectsResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(10)),
    affectedRegions: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(10)),
    extentBand: aspectsExtentBandSchema,
  }),
);

export type AspectsExtentBand = typeof aspectsExtentBandSchema.Type;
export type AspectsInput = typeof aspectsInputSchema.Type;
export type AspectsResult = typeof aspectsResultSchema.Type;
