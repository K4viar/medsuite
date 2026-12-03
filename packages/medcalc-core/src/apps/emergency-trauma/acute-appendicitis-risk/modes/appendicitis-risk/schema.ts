import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const reboundSeveritySchema = Schema.Literals(["none", "light", "medium", "strong"]);

export const appendicitisRiskInputSchema = Schema.Struct({
  vomiting: Schema.Boolean,
  rightLowerQuadrantPain: Schema.Boolean,
  reboundOrDefense: reboundSeveritySchema,
  temperatureC: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(25)).check(
    Schema.isLessThanOrEqualTo(45),
  ),
  neutrophilPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  wbc: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  crp: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
});

export type ReboundSeverity = typeof reboundSeveritySchema.Type;
export type AppendicitisRiskInput = typeof appendicitisRiskInputSchema.Type;

const binaryComponentSchema = Schema.Finite.check(Schema.isInt())
  .check(Schema.isGreaterThanOrEqualTo(0))
  .check(Schema.isLessThanOrEqualTo(1));

export const appendicitisRiskRawResultSchema = Schema.Struct({
  score: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(12)),
  riskBand: Schema.Literals(["low", "intermediate", "high"]),
  components: Schema.Struct({
    vomiting: binaryComponentSchema,
    rightLowerQuadrantPain: binaryComponentSchema,
    reboundOrDefense: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(3)),
    temperature: binaryComponentSchema,
    neutrophils: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(2)),
    wbc: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(2)),
    crp: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(2)),
  }),
});

export type AppendicitisRiskRawResult = typeof appendicitisRiskRawResultSchema.Type;

export const appendicitisRiskResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: appendicitisRiskRawResultSchema.fields.score,
    riskBand: appendicitisRiskRawResultSchema.fields.riskBand,
    components: appendicitisRiskRawResultSchema.fields.components,
  }),
);

export type AppendicitisRiskResult = typeof appendicitisRiskResultSchema.Type;
