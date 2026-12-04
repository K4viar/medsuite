import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const fib4ClinicalContextSchema = Schema.Literals([
  "masld-prediabetes-or-type2-diabetes",
  "masld-other",
  "chronic-hepatitis-c",
]);

export const fib4RiskBandSchema = Schema.Literals(["low", "indeterminate", "high", "limited"]);

export const fib4InputSchema = Schema.Struct({
  clinicalContext: fib4ClinicalContextSchema,
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  hasAcuteIllness: Schema.Boolean,
  astUL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(5000),
  ),
  altUL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(5000),
  ),
  platelets10e9L: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(2000),
  ),
});

export const fib4ResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
    score: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
    clinicalContext: fib4ClinicalContextSchema,
    riskBand: fib4RiskBandSchema,
  }),
);

export type Fib4ClinicalContext = typeof fib4ClinicalContextSchema.Type;
export type Fib4Input = typeof fib4InputSchema.Type;
export type Fib4Result = typeof fib4ResultSchema.Type;
export type Fib4RiskBand = typeof fib4RiskBandSchema.Type;
