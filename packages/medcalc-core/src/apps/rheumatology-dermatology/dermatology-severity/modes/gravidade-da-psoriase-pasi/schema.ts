import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

const regionSchema = Schema.Struct({
  erythema: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(4)),
  induration: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(4)),
  scaling: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(4)),
  area: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(6)),
});

export const pasiInputSchema = Schema.Struct({
  head: regionSchema,
  upperLimbs: regionSchema,
  trunk: regionSchema,
  lowerLimbs: regionSchema,
});

export const pasiResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(72),
    ),
    severityBand: Schema.Literals(["none-to-mild", "moderate", "severe"]),
  }),
);

export type PasiInput = typeof pasiInputSchema.Type;
export type PasiRegionInput = typeof regionSchema.Type;
export type PasiResult = typeof pasiResultSchema.Type;
