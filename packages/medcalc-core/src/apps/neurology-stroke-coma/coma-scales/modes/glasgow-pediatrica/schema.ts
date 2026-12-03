import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

import { gcsInputSchema } from "../gcs/schema";

export const PEDIATRIC_GCS_MAX_AGE_MONTHS = 59;

export const pediatricGcsInputSchema = gcsInputSchema.pipe(
  Schema.fieldsAssign({
    ageMonths: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(PEDIATRIC_GCS_MAX_AGE_MONTHS)),
  }),
);

export type PediatricGcsInput = typeof pediatricGcsInputSchema.Type;

export const pediatricGcsSeveritySchema = Schema.Literals(["mild", "moderate", "severe"]);

export const pediatricGcsResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.NullOr(
      Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(3))
        .check(Schema.isLessThanOrEqualTo(15)),
    ),
    severityBand: Schema.NullOr(pediatricGcsSeveritySchema),
    isComplete: Schema.Boolean,
    notation: Schema.String,
  }),
);

export type PediatricGcsSeverity = typeof pediatricGcsSeveritySchema.Type;
export type PediatricGcsResult = typeof pediatricGcsResultSchema.Type;
