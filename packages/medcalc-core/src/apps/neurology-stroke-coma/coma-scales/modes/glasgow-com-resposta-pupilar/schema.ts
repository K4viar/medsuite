import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

import { gcsInputSchema } from "../gcs/schema";

export const gcspInputSchema = gcsInputSchema.pipe(
  Schema.fieldsAssign({
    adultTraumaticBrainInjury: Schema.Literal(true),
    unreactivePupils: Schema.Union([
      Schema.Literal(0),
      Schema.Literal(1),
      Schema.Literal(2),
      Schema.Literal("not-testable"),
    ]),
  }),
);

export type GcspInput = typeof gcspInputSchema.Type;

export const gcspResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    gcsScore: Schema.NullOr(
      Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(3))
        .check(Schema.isLessThanOrEqualTo(15)),
    ),
    pupilReactivityScore: Schema.NullOr(
      Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(2)),
    ),
    gcspScore: Schema.NullOr(
      Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(1))
        .check(Schema.isLessThanOrEqualTo(15)),
    ),
    isComplete: Schema.Boolean,
    notation: Schema.String,
  }),
);

export type GcspResult = typeof gcspResultSchema.Type;
