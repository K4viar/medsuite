import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

const dDimerFields = {
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(130)),
  dDimer: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(100000),
  ),
  dDimerUnit: Schema.Literals(["feu-ng-ml", "ddu-ng-ml"]),
} as const;

export const wellsPeInputSchema = Schema.Struct({
  mode: Schema.Literal("wells-pe"),
  ageYears: dDimerFields.ageYears,
  clinicalSignsDvt: Schema.Boolean,
  peMostLikelyDiagnosis: Schema.Boolean,
  heartRateGt100: Schema.Boolean,
  immobilizationOrSurgery: Schema.Boolean,
  previousDvtOrPe: Schema.Boolean,
  hemoptysis: Schema.Boolean,
  activeCancer: Schema.Boolean,
});

export const percInputSchema = Schema.Struct({
  mode: Schema.Literal("perc"),
  ageYears: dDimerFields.ageYears,
  lowClinicalProbability: Schema.Boolean,
  heartRateLt100: Schema.Boolean,
  oxygenSaturationGte95: Schema.Boolean,
  noHemoptysis: Schema.Boolean,
  noEstrogenUse: Schema.Boolean,
  noPriorDvtOrPe: Schema.Boolean,
  noUnilateralLegSwelling: Schema.Boolean,
  noRecentSurgeryOrTrauma: Schema.Boolean,
});

export const ageAdjustedDimerInputSchema = Schema.Struct({
  mode: Schema.Literal("age-adjusted-d-dimer"),
  pretestProbability: Schema.Literals(["low", "intermediate", "high"]),
  ...dDimerFields,
});

export const yearsInputSchema = Schema.Struct({
  mode: Schema.Literal("years"),
  ageYears: dDimerFields.ageYears,
  pretestProbability: Schema.Literals(["low", "intermediate", "high"]),
  clinicalSignsDvt: Schema.Boolean,
  hemoptysis: Schema.Boolean,
  peMostLikelyDiagnosis: Schema.Boolean,
  dDimer: dDimerFields.dDimer,
  dDimerUnit: dDimerFields.dDimerUnit,
});

export const wellsDvtInputSchema = Schema.Struct({
  mode: Schema.Literal("wells-dvt"),
  ageYears: dDimerFields.ageYears,
  activeCancer: Schema.Boolean,
  paralysisParesisOrCast: Schema.Boolean,
  bedriddenOrMajorSurgery: Schema.Boolean,
  localizedTenderness: Schema.Boolean,
  entireLegSwollen: Schema.Boolean,
  calfSwellingGte3cm: Schema.Boolean,
  pittingEdema: Schema.Boolean,
  collateralSuperficialVeins: Schema.Boolean,
  previousDvt: Schema.Boolean,
  alternativeDiagnosisAtLeastAsLikely: Schema.Boolean,
});

export const vteDiagnosticInputSchema = Schema.Union([
  wellsPeInputSchema,
  percInputSchema,
  ageAdjustedDimerInputSchema,
  yearsInputSchema,
  wellsDvtInputSchema,
]);

export type VteDiagnosticInput = typeof vteDiagnosticInputSchema.Type;
export type WellsPeInput = typeof wellsPeInputSchema.Type;
export type PercInput = typeof percInputSchema.Type;
export type AgeAdjustedDimerInput = typeof ageAdjustedDimerInputSchema.Type;
export type YearsInput = typeof yearsInputSchema.Type;
export type WellsDvtInput = typeof wellsDvtInputSchema.Type;

export const vteDiagnosticRawResultSchema = Schema.Union([
  Schema.Struct({
    mode: Schema.Literal("wells-pe"),
    score: Schema.Finite,
    simplifiedProbability: Schema.Literals(["pe-unlikely", "pe-likely"]),
    threeTierProbability: Schema.Literals(["low", "moderate", "high"]),
  }),
  Schema.Struct({
    mode: Schema.Literal("perc"),
    criteriaNegativeCount: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(8)),
    isApplicable: Schema.Boolean,
    isPercNegative: Schema.Boolean,
    failedCriteria: Schema.Array(Schema.String),
  }),
  Schema.Struct({
    mode: Schema.Literal("age-adjusted-d-dimer"),
    threshold: Schema.Finite,
    dDimer: Schema.Finite,
    dDimerUnit: Schema.Literals(["feu-ng-ml", "ddu-ng-ml"]),
    pretestProbability: Schema.Literals(["low", "intermediate", "high"]),
    isApplicable: Schema.Boolean,
    isBelowThreshold: Schema.NullOr(Schema.Boolean),
  }),
  Schema.Struct({
    mode: Schema.Literal("years"),
    yearsCriteriaCount: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(3)),
    threshold: Schema.NullOr(Schema.Finite),
    pretestProbability: Schema.Literals(["low", "intermediate", "high"]),
    isApplicable: Schema.Boolean,
    dDimer: Schema.Finite,
    dDimerUnit: Schema.Literals(["feu-ng-ml", "ddu-ng-ml"]),
    isBelowThreshold: Schema.NullOr(Schema.Boolean),
    triggeredCriteria: Schema.Array(Schema.String),
  }),
  Schema.Struct({
    mode: Schema.Literal("wells-dvt"),
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(-2))
      .check(Schema.isLessThanOrEqualTo(9)),
    probability: Schema.Literals(["dvt-unlikely", "dvt-likely"]),
    threeTierProbability: Schema.Literals(["low", "moderate", "high"]),
  }),
]);

export type VteDiagnosticRawResult = typeof vteDiagnosticRawResultSchema.Type;

export const vteDiagnosticResultSchema = Schema.Union([
  vteDiagnosticRawResultSchema.members[0].pipe(
    Schema.fieldsAssign({ interpretation: clinicalInterpretationSchema }),
  ),
  vteDiagnosticRawResultSchema.members[1].pipe(
    Schema.fieldsAssign({ interpretation: clinicalInterpretationSchema }),
  ),
  vteDiagnosticRawResultSchema.members[2].pipe(
    Schema.fieldsAssign({ interpretation: clinicalInterpretationSchema }),
  ),
  vteDiagnosticRawResultSchema.members[3].pipe(
    Schema.fieldsAssign({ interpretation: clinicalInterpretationSchema }),
  ),
  vteDiagnosticRawResultSchema.members[4].pipe(
    Schema.fieldsAssign({ interpretation: clinicalInterpretationSchema }),
  ),
]);

export type VteDiagnosticResult = typeof vteDiagnosticResultSchema.Type;
