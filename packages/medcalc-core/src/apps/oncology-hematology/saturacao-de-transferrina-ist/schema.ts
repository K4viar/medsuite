import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const transferrinSaturationInputSchema = Schema.Struct({
  serumIronUgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(1000),
  ),
  tibcUgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(2000),
  ),
});

export const transferrinSaturationResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    transferrinSaturationPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(100_000),
    ),
  }),
);

export type TransferrinSaturationInput = typeof transferrinSaturationInputSchema.Type;
export type TransferrinSaturationResult = typeof transferrinSaturationResultSchema.Type;
