import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const alvaradoInputSchema = Schema.Struct({
  migrationToRightLowerQuadrant: Schema.Boolean,
  anorexia: Schema.Boolean,
  nauseaOrVomiting: Schema.Boolean,
  rightLowerQuadrantTenderness: Schema.Boolean,
  reboundPain: Schema.Boolean,
  temperatureC: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(25)).check(
    Schema.isLessThanOrEqualTo(45),
  ),
  wbc: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  leftShiftOrNeutrophilia: Schema.Boolean,
});

export type AlvaradoInput = typeof alvaradoInputSchema.Type;

export const alvaradoRiskBandSchema = Schema.Literals([
  "low",
  "compatible",
  "probable",
  "veryProbable",
]);

export const alvaradoResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(10)),
    riskBand: alvaradoRiskBandSchema,
  }),
);

export type AlvaradoRiskBand = typeof alvaradoRiskBandSchema.Type;
export type AlvaradoResult = typeof alvaradoResultSchema.Type;
