import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const parklandProtocolSchema = Schema.Literals(["brazil-ms-4", "aba-2024-2"]);

export const parklandInputSchema = Schema.Struct({
  protocol: parklandProtocolSchema,
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  hasRenalOrHeartFailure: Schema.Boolean,
  weightKg: Schema.Finite.check(Schema.isGreaterThan(0)).check(Schema.isLessThanOrEqualTo(500)),
  tbsaPercent: Schema.Finite.check(Schema.isGreaterThan(0)).check(Schema.isLessThanOrEqualTo(100)),
  hoursSinceBurn: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(24),
  ),
  fluidAlreadyGivenMl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(500000),
  ),
});

export const parklandResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    protocol: parklandProtocolSchema,
    coefficientMlKgPercent: Schema.Union([Schema.Literal(2), Schema.Literal(4)]),
    value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(200000),
    ),
    totalFirst24hMl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(200000),
    ),
    first8hMl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(100000),
    ),
    next16hMl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(100000),
    ),
    suggestedCurrentRateMlH: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  }),
);

export type ParklandProtocol = typeof parklandProtocolSchema.Type;
export type ParklandInput = typeof parklandInputSchema.Type;
export type ParklandResult = typeof parklandResultSchema.Type;
