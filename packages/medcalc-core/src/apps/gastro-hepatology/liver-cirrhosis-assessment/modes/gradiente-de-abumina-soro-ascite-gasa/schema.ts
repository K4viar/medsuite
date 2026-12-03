import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const saagInputSchema = Schema.Struct({
  serumAlbuminGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(8),
  ),
  ascitesAlbuminGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(8),
  ),
});

export const saagResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    saagGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(-7.9)).check(
      Schema.isLessThanOrEqualTo(8),
    ),
    portalHypertensionPattern: Schema.Boolean,
  }),
);

export type SaagInput = typeof saagInputSchema.Type;
export type SaagResult = typeof saagResultSchema.Type;
