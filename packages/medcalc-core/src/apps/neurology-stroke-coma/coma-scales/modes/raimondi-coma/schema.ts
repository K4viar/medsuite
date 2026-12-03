import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const raimondiComaInputSchema = Schema.Struct({
  ageMonths: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(1))
    .check(Schema.isLessThanOrEqualTo(36)),
  closedHeadInjury: Schema.Literal(true),
  ocular: Schema.Union([
    Schema.Literal(1),
    Schema.Literal(2),
    Schema.Literal(3),
    Schema.Literal(4),
    Schema.Literal("not-testable"),
  ]),
  verbalRespiration: Schema.Union([
    Schema.Literal(1),
    Schema.Literal(2),
    Schema.Literal(3),
    Schema.Literal("not-testable"),
  ]),
  motor: Schema.Union([
    Schema.Literal(1),
    Schema.Literal(2),
    Schema.Literal(3),
    Schema.Literal(4),
    Schema.Literal("not-testable"),
  ]),
});

export const raimondiComaResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.NullOr(
      Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(3))
        .check(Schema.isLessThanOrEqualTo(11)),
    ),
    isComplete: Schema.Boolean,
    notation: Schema.String,
  }),
);

export type RaimondiComaInput = typeof raimondiComaInputSchema.Type;
export type RaimondiComaResult = typeof raimondiComaResultSchema.Type;
