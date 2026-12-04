import { Schema } from "effect";
import { strictStruct } from "../../../../../shared/schema";

import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

const creatinineSample = Schema.Struct({
  mgDl: Schema.Finite.check(Schema.isGreaterThan(0)),
  collectedAtUnixMinute: Schema.Finite.check(Schema.isInt()),
});

const rate = strictStruct(
  Schema.Struct({
    hours: Schema.Finite.check(Schema.isGreaterThan(0)),
    rateMlKgH: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  }),
);

const volume = strictStruct(
  Schema.Struct({
    hours: Schema.Finite.check(Schema.isGreaterThan(0)),
    volumeMl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
    weightKg: Schema.Finite.check(Schema.isGreaterThan(0)),
  }),
);

export const patientContext = {
  riseKnownWithinSevenDays: Schema.optional(Schema.Boolean),
  priorQualifyingCreatinineRise: Schema.optional(Schema.Boolean),
  startedKrtForAki: Schema.optional(Schema.Boolean),
  ageYears: Schema.optional(
    Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
  ),
  pediatricEgfrMlMin173m2: Schema.optional(Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0))),
  pediatricEgfrDeclined: Schema.optional(Schema.Boolean),
};

export const kdigoAkiInputSchema = Schema.Struct({
  ...patientContext,
  baselineCreatinine: Schema.optional(creatinineSample),
  currentCreatinine: Schema.optional(creatinineSample),
  recentCreatinine: Schema.optional(creatinineSample),
  urineWindows: Schema.optional(Schema.Array(Schema.Union([rate, volume])).pipe(Schema.mutable)),
});

export type KdigoAkiInput = typeof kdigoAkiInputSchema.Type;

const stage = Schema.NullOr(
  Schema.Union([Schema.Literal(0), Schema.Literal(1), Schema.Literal(2), Schema.Literal(3)]),
);

export const kdigoAkiResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    status: Schema.Literals(["indeterminate", "minimum", "classified"]),
    stage,
    creatinineStage: stage,
    urineStage: stage,
    krtStage: stage,
    pediatricEgfrStage: stage,
  }),
);
