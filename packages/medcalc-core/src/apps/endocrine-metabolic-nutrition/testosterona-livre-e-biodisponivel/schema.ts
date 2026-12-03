import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const testosteroneInputSchema = Schema.Struct({
  totalTestosteroneNmolL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(200),
  ),
  shbgNmolL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
  albuminGDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(7),
  ),
});

export const testosteroneResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    freeTestosteroneNmolL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(200),
    ),
    freeTestosteronePgMl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(57_684),
    ),
    bioavailableTestosteroneNmolL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(200),
    ),
    bioavailableTestosteroneNgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(5_768.4),
    ),
    freeFractionPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(100),
    ),
    bioavailableFractionPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(100),
    ),
  }),
);

export type TestosteroneInput = typeof testosteroneInputSchema.Type;
export type TestosteroneResult = typeof testosteroneResultSchema.Type;
