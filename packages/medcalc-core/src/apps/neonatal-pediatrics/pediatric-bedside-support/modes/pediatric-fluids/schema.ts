import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

export const pediatricFluidsInputSchema = Schema.Struct({
  ageMonths: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(1))
    .check(Schema.isLessThanOrEqualTo(216)),
  weightKg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.5)).check(
    Schema.isLessThanOrEqualTo(120),
  ),
  bolusMlPerKg: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(10)).check(Schema.isLessThanOrEqualTo(20)),
  ),
  dehydrationPercent: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(15)),
  ),
  highRiskContext: Schema.Boolean,
});

export type PediatricFluidsInput = typeof pediatricFluidsInputSchema.Type;

export const pediatricFluidsRawResultSchema = Schema.Struct({
  hourlyMaintenanceMl: Schema.Finite,
  dailyMaintenanceMl: Schema.Finite,
  bolusMl: Schema.NullOr(Schema.Finite),
  fluidDeficitMl: Schema.NullOr(Schema.Finite),
  maintenanceSegments: Schema.Array(Schema.String),
});

export type PediatricFluidsRawResult = typeof pediatricFluidsRawResultSchema.Type;

export const pediatricFluidsResultSchema = pediatricFluidsRawResultSchema.pipe(
  Schema.fieldsAssign({
    interpretation: clinicalInterpretationSchema,
  }),
);

export type PediatricFluidsResult = typeof pediatricFluidsResultSchema.Type;
