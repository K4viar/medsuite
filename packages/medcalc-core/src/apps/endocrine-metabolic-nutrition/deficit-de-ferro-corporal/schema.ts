import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const ironDeficitInputSchema = Schema.Struct({
  weightKg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(500),
  ),
  currentHemoglobinGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(25),
  ),
  targetHemoglobinGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(25),
  ),
  ironStoresMg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(2000),
  ),
}).check(
  Schema.makeFilter((input) =>
    input.targetHemoglobinGdl >= input.currentHemoglobinGdl
      ? undefined
      : {
          path: ["targetHemoglobinGdl"],
          issue: "Hemoglobina alvo deve ser maior ou igual à atual.",
        },
  ),
);

export const ironDeficitResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
    totalIronDeficitMg: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
    hemoglobinDeficitGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  }),
);

export type IronDeficitInput = typeof ironDeficitInputSchema.Type;
export type IronDeficitResult = typeof ironDeficitResultSchema.Type;
