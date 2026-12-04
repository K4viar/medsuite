import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

export const curb65InputSchema = Schema.Struct({
  mode: Schema.Literals(["curb-65", "crb-65"]),
  confusion: Schema.Boolean,
  respiratoryRate: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(4)).check(
    Schema.isLessThanOrEqualTo(80),
  ),
  systolicBloodPressure: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
  diastolicBloodPressure: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(
    Schema.isLessThanOrEqualTo(200),
  ),
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(130)),
  urea: Schema.optional(
    Schema.Struct({
      value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
      unit: Schema.Literals(["mmol-l", "mg-dl", "bun-mg-dl"]),
    }),
  ),
});

export type Curb65Input = typeof curb65InputSchema.Type;

export const curb65ResultSchema = Schema.Struct({
  mode: Schema.Literals(["curb-65", "crb-65"]),
  score: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(5)),
  criteria: Schema.Struct({
    confusion: Schema.Boolean,
    urea: Schema.NullOr(Schema.Boolean),
    respiratoryRate: Schema.Boolean,
    bloodPressure: Schema.Boolean,
    age65: Schema.Boolean,
  }),
  ureaEvaluated: Schema.Boolean,
  interpretation: clinicalInterpretationSchema,
  scoreBands: Schema.Array(
    Schema.Struct({
      key: Schema.String,
      label: Schema.String,
      min: Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(5)),
      max: Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(5)),
      tone: Schema.Literals(["info", "warning", "danger"]),
      shortLabel: Schema.optional(Schema.String),
    }),
  ).check(Schema.isMinLength(3), Schema.isMaxLength(3)),
});

export type Curb65Result = typeof curb65ResultSchema.Type;
