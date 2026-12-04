import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const asthmaControlLevelSchema = Schema.Literals([
  "well-controlled",
  "partly-controlled",
  "uncontrolled",
]);

export const asthmaControlInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(6))
    .check(Schema.isLessThanOrEqualTo(130)),
  hasDaytimeSymptomsMoreThanTwicePerWeek: Schema.Boolean,
  hasAnyNightWakingDueToAsthma: Schema.Boolean,
  hasRelieverUseMoreThanTwicePerWeek: Schema.Boolean,
  hasAnyActivityLimitation: Schema.Boolean,
});

export const asthmaControlResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(4)),
    controlLevel: asthmaControlLevelSchema,
  }),
);

export type AsthmaControlInput = typeof asthmaControlInputSchema.Type;
export type AsthmaControlLevel = typeof asthmaControlLevelSchema.Type;
export type AsthmaControlResult = typeof asthmaControlResultSchema.Type;
