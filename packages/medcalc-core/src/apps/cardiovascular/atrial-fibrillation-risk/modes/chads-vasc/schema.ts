import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

export const chadsVascAgeGroupSchema = Schema.Literals(["<65", "65-74", "≥75"]);
export const chadsVascSexSchema = Schema.Literals(["male", "female"]);

export const chadsVascInputSchema = Schema.Struct({
  congestiveHeartFailure: Schema.Boolean,
  hypertension: Schema.Boolean,
  ageGroup: chadsVascAgeGroupSchema,
  diabetes: Schema.Boolean,
  vascularDisease: Schema.Boolean,
  strokeTia: Schema.Boolean,
  sex: chadsVascSexSchema,
});

export type ChadsVascInput = typeof chadsVascInputSchema.Type;

export const chadsVascRiskLevelSchema = Schema.Literals(["low", "moderate", "high"]);
export const chadsVascRecommendationLevelSchema = Schema.Literals([
  "none",
  "consider",
  "recommend",
]);
export const chadsVascTreatmentThresholdSchema = Schema.Literals(["va-0", "va-1", "va-2+"]);

export const chadsVaFactorKeySchema = Schema.Literals([
  "congestiveHeartFailure",
  "hypertension",
  "age75plus",
  "age65to74",
  "diabetes",
  "vascularDisease",
  "strokeTia",
]);

export const chadsVascFactorKeySchema = Schema.Literals([
  "congestiveHeartFailure",
  "hypertension",
  "age75plus",
  "age65to74",
  "diabetes",
  "vascularDisease",
  "strokeTia",
  "female",
]);

export const chadsVascBreakdownSchema = Schema.Struct({
  congestiveHeartFailure: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(1)),
  hypertension: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(1)),
  age75plus: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(2)),
  age65to74: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(1)),
  diabetes: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(1)),
  vascularDisease: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(1)),
  strokeTia: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(2)),
  female: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(1)),
});

export const chadsVascRawResultSchema = Schema.Struct({
  cha2ds2VaScore: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(8)),
  score: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(9)),
  riskLevel: chadsVascRiskLevelSchema,
  recommendationLevel: chadsVascRecommendationLevelSchema,
  strokeRisk: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  thromboembolismRisk: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  breakdown: chadsVascBreakdownSchema,
  activeFactorKeys: Schema.Array(chadsVascFactorKeySchema),
  cha2ds2VaActiveFactorKeys: Schema.Array(chadsVaFactorKeySchema),
  treatmentThreshold: chadsVascTreatmentThresholdSchema,
  femaleSexOnly: Schema.Boolean,
});

export type ChadsVascRawResult = typeof chadsVascRawResultSchema.Type;

export const chadsVascResultSchema = chadsVascRawResultSchema.pipe(
  Schema.fieldsAssign({
    interpretation: clinicalInterpretationSchema,
  }),
);

export type ChadsVascResult = typeof chadsVascResultSchema.Type;
