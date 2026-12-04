import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const tokuhashiBandSchema = Schema.Literals(["short", "intermediate", "long"]);

export const tokuhashiInputSchema = Schema.Struct({
  performanceStatusPoints: Schema.Union([Schema.Literal(0), Schema.Literal(1), Schema.Literal(2)]),
  extraspinalBoneMetastasesPoints: Schema.Union([
    Schema.Literal(0),
    Schema.Literal(1),
    Schema.Literal(2),
  ]),
  vertebralBodyMetastasesPoints: Schema.Union([
    Schema.Literal(0),
    Schema.Literal(1),
    Schema.Literal(2),
  ]),
  visceralMetastasesPoints: Schema.Union([Schema.Literal(0), Schema.Literal(1), Schema.Literal(2)]),
  primaryTumorPoints: Schema.Union([
    Schema.Literal(0),
    Schema.Literal(1),
    Schema.Literal(2),
    Schema.Literal(3),
    Schema.Literal(4),
    Schema.Literal(5),
  ]),
  spinalCordPalsyPoints: Schema.Union([Schema.Literal(0), Schema.Literal(1), Schema.Literal(2)]),
});

export const tokuhashiResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(15)),
    prognosisBand: tokuhashiBandSchema,
  }),
);

export type TokuhashiInput = typeof tokuhashiInputSchema.Type;
export type TokuhashiResult = typeof tokuhashiResultSchema.Type;
export type TokuhashiBand = typeof tokuhashiBandSchema.Type;
