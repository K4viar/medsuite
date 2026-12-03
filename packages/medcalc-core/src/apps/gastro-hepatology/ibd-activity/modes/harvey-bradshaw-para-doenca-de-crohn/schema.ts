import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const harveyBradshawActivitySchema = Schema.Literals([
  "remission",
  "mild-moderate",
  "moderate-severe",
]);

export const harveyBradshawInputSchema = Schema.Struct({
  wellBeingScore: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(4)),
  abdominalPainScore: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(3)),
  liquidStoolsPerDay: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
  abdominalMassScore: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(3)),
  hasArthralgia: Schema.Boolean,
  hasUveitis: Schema.Boolean,
  hasErythemaNodosum: Schema.Boolean,
  hasAphthousUlcers: Schema.Boolean,
  hasPyodermaGangrenosum: Schema.Boolean,
  hasAnalFissure: Schema.Boolean,
  hasNewFistula: Schema.Boolean,
  hasAbscess: Schema.Boolean,
});

export const harveyBradshawResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.makeFilter((value) => (Number.isInteger(value) ? undefined : "Invalid input")),
    ),
    activity: harveyBradshawActivitySchema,
    complicationCount: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(8)),
  }),
);

export type HarveyBradshawActivity = typeof harveyBradshawActivitySchema.Type;
export type HarveyBradshawInput = typeof harveyBradshawInputSchema.Type;
export type HarveyBradshawResult = typeof harveyBradshawResultSchema.Type;
