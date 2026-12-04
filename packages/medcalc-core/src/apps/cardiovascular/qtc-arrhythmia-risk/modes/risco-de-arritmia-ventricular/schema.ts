import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const tisdaleSexSchema = Schema.Literals(["male", "female"]);
export const qtcProlongingDrugCountSchema = Schema.Literals(["none", "one", "two-or-more"]);
export const tisdaleRiskBandSchema = Schema.Literals(["low", "moderate", "high"]);

export const ventricularArrhythmiaRiskInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  isInCardiacCareUnit: Schema.Boolean,
  qtcIsAdmissionBazett: Schema.Boolean,
  hasFullyPacedVentricularRhythm: Schema.Boolean,
  sex: tisdaleSexSchema,
  isTakingLoopDiuretic: Schema.Boolean,
  potassiumMeqL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(8),
  ),
  qtcMs: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(250)).check(
    Schema.isLessThanOrEqualTo(700),
  ),
  hasAcuteMyocardialInfarction: Schema.Boolean,
  hasSepsis: Schema.Boolean,
  hasHeartFailure: Schema.Boolean,
  qtcProlongingDrugCount: qtcProlongingDrugCountSchema,
});

export const ventricularArrhythmiaRiskResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    riskBand: tisdaleRiskBandSchema,
    qtcProlongationIncidencePercent: Schema.Finite,
  }),
);

export type QtcProlongingDrugCount = typeof qtcProlongingDrugCountSchema.Type;
export type TisdaleRiskBand = typeof tisdaleRiskBandSchema.Type;
export type TisdaleSex = typeof tisdaleSexSchema.Type;
export type VentricularArrhythmiaRiskInput = typeof ventricularArrhythmiaRiskInputSchema.Type;
export type VentricularArrhythmiaRiskResult = typeof ventricularArrhythmiaRiskResultSchema.Type;
