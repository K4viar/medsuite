import { Schema } from "effect";
import { strictStruct } from "../../../shared/schema";

import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const aldreteActivitySchema = Schema.Literals([
  "movesFourExtremities",
  "movesTwoExtremities",
  "movesNoExtremities",
]);
export const aldreteRespirationSchema = Schema.Literals([
  "deepBreathAndCough",
  "dyspneaOrLimited",
  "apnea",
]);
export const aldreteCirculationSchema = Schema.Literals([
  "bpWithin20Percent",
  "bpWithin20To49Percent",
  "bpBeyond50Percent",
]);
export const aldreteConsciousnessSchema = Schema.Literals([
  "fullyAwake",
  "arousable",
  "notResponding",
]);
export const aldreteOxygenationSchema = Schema.Literals([
  "saturationAbove92RoomAir",
  "needsOxygenFor90",
  "atOrBelow90DespiteOxygen",
]);

export const aldreteInputSchema = strictStruct(
  Schema.Struct({
    activity: aldreteActivitySchema,
    respiration: aldreteRespirationSchema,
    circulation: aldreteCirculationSchema,
    consciousness: aldreteConsciousnessSchema,
    oxygenation: aldreteOxygenationSchema,
  }),
);

export const aldreteResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(10)),
    maxScore: Schema.Literal(10),
    isAtOrAbovePhaseOneThreshold: Schema.Boolean,
  }),
);

export type AldreteInput = typeof aldreteInputSchema.Type;
export type AldreteResult = typeof aldreteResultSchema.Type;
