import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const urineProteinCreatinineInputSchema = Schema.Struct({
  isAdult: Schema.Boolean,
  isPregnant: Schema.Boolean,
  urineProteinMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(10000),
  ),
  urineCreatinineMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(10000),
  ),
});

export const urineProteinCreatinineResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    ratioMgMg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(100_000),
    ),
    ratioMgG: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(100_000_000),
    ),
  }),
);

export type UrineProteinCreatinineInput = typeof urineProteinCreatinineInputSchema.Type;
export type UrineProteinCreatinineResult = typeof urineProteinCreatinineResultSchema.Type;
