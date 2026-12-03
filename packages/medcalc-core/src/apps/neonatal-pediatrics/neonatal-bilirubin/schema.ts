import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../shared/clinical/index";

export const neonatalBilirubinProtocolSchema = Schema.Literals(["aap", "bhutani", "sbp"]);
export const neonatalBilirubinRiskSchema = Schema.Literals(["noRisk", "risk"]);
export const neonatalBilirubinMeasureTypeSchema = Schema.Literals(["bst", "btc"]);
export const neonatalBilirubinUrgencySchema = Schema.Literals([
  "safe",
  "caution",
  "phototherapy",
  "escalation",
  "exchange",
]);
export const neonatalBilirubinBhutaniZoneSchema = Schema.Literals([
  "low",
  "lowInter",
  "highInter",
  "high",
  "indeterminate",
]);

export const neonatalBilirubinGaSchema = Schema.Finite.check(Schema.isInt())
  .check(Schema.isGreaterThanOrEqualTo(22))
  .check(Schema.isLessThanOrEqualTo(45));

const aapFactors = Schema.Struct({
  isoimmune: Schema.Boolean,
  sepsis: Schema.Boolean,
  albumin: Schema.Boolean,
  instability: Schema.Boolean,
});
const sbpFactors = Schema.Struct({
  isoimmune: Schema.Boolean,
  lethargy: Schema.Boolean,
  albumin: Schema.Boolean,
  hemolysis: Schema.optional(Schema.Boolean),
  lowAlbumin: Schema.optional(Schema.Boolean),
  rapidRise: Schema.optional(Schema.Boolean),
  clinicalInstability: Schema.optional(Schema.Boolean),
  earlyJaundice: Schema.optional(Schema.Boolean),
  rhAboIncompat: Schema.optional(Schema.Boolean),
  cephalohematoma: Schema.optional(Schema.Boolean),
  breastfeedingDiff: Schema.optional(Schema.Boolean),
  siblingPhototherapy: Schema.optional(Schema.Boolean),
  asianDescent: Schema.optional(Schema.Boolean),
  maleSex: Schema.optional(Schema.Boolean),
});

export type NeuroRiskFactors = typeof aapFactors.Type;
export type EpiRiskFactors = typeof sbpFactors.Type;

const aapRisk = Schema.Union([
  neonatalBilirubinRiskSchema,
  Schema.Struct({ factors: aapFactors, confirmedAbsent: Schema.Boolean }),
]);
const sbpRisk = Schema.Union([
  neonatalBilirubinRiskSchema,
  Schema.Struct({ factors: sbpFactors, confirmedAbsent: Schema.Boolean }),
]);
const aapChartInput = Schema.Struct({
  protocol: Schema.Literal("aap"),
  ga: neonatalBilirubinGaSchema.check(Schema.isGreaterThanOrEqualTo(35)),
  risk: aapRisk,
  risingOnPhototherapy: Schema.optional(Schema.Boolean),
});
const sbpChartInput = Schema.Struct({
  protocol: Schema.Literal("sbp"),
  ga: neonatalBilirubinGaSchema,
  risk: sbpRisk,
  birthGestationalDays: Schema.optional(
    Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(6)),
  ),
});
const evaluationFields = {
  operation: Schema.optional(Schema.Never),
  bilirubinTotal: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(60),
  ),
  measureType: neonatalBilirubinMeasureTypeSchema,
  isUnderPhototherapy: Schema.Boolean,
};

const bhutaniSampleAge = Schema.Finite.check(Schema.isGreaterThanOrEqualTo(18)).check(
  Schema.isLessThanOrEqualTo(72),
);
export const isBhutaniSampleAge = Schema.is(bhutaniSampleAge);

export const neonatalBilirubinInputSchema = Schema.Union([
  aapChartInput.pipe(
    Schema.fieldsAssign({
      ...evaluationFields,
      ageHours: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
        Schema.isLessThanOrEqualTo(359),
      ),
    }),
  ),
  sbpChartInput
    .pipe(
      Schema.fieldsAssign({
        ...evaluationFields,
        ageHours: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
          Schema.isLessThanOrEqualTo(168),
        ),
      }),
    )
    .check(
      Schema.makeFilter(({ ga, ageHours }) =>
        ga < 35 || ageHours >= 24
          ? undefined
          : {
              path: ["ageHours"],
              issue: "As tabelas SBP para RN com IG ≥35 semanas começam com 24 horas de vida.",
            },
      ),
    ),
  Schema.Struct({
    protocol: Schema.Literal("bhutani"),
    birthWeightGrams: Schema.optional(
      Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThan(0)),
    ),
    cohortConfirmed: Schema.optional(Schema.Boolean),
    ga: neonatalBilirubinGaSchema.check(Schema.isGreaterThanOrEqualTo(35)),
    risk: neonatalBilirubinRiskSchema,
    ...evaluationFields,
    ageHours: bhutaniSampleAge,
  }),
]).annotate({ formDiscriminator: "protocol" });

export type NeonatalBilirubinInput = typeof neonatalBilirubinInputSchema.Type;

export const neonatalBilirubinMeasurementSchema = Schema.Struct({
  id: Schema.String,
  ageHours: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  unit: Schema.Literal("mg/dL"),
  type: neonatalBilirubinMeasureTypeSchema,
});

export const neonatalBilirubinBhutaniThresholdsSchema = Schema.Struct({
  percentile40: Schema.Finite,
  percentile75: Schema.Finite,
  percentile95: Schema.Finite,
});

export const neonatalBilirubinRawResultSchema = Schema.Struct({
  protocol: neonatalBilirubinProtocolSchema,
  bhutaniThresholds: Schema.NullOr(neonatalBilirubinBhutaniThresholdsSchema),
  urgency: Schema.NullOr(neonatalBilirubinUrgencySchema),
  zone: Schema.NullOr(neonatalBilirubinBhutaniZoneSchema),
  primaryDeltaLabel: Schema.NullOr(Schema.String),
  secondaryDeltaLabel: Schema.NullOr(Schema.String),
  activePhototherapyThreshold: Schema.NullOr(Schema.Finite),
  activeEscalationThreshold: Schema.NullOr(Schema.Finite),
  activeExchangeThreshold: Schema.NullOr(Schema.Finite),
  gaBucket: Schema.NullOr(
    Schema.Literals(["less_28", "28_29", "30_31", "32_33", "34", "35_37", "38_plus"]),
  ),
  riskAdjustmentNote: Schema.NullOr(Schema.String),
  suspensionThreshold: Schema.NullOr(Schema.Finite),
  suspensionStatus: Schema.NullOr(
    Schema.Literals(["not-applicable", "continue", "eligible", "review"]),
  ),
  latestMeasurement: neonatalBilirubinMeasurementSchema,
});

export const neonatalBilirubinResultSchema = neonatalBilirubinRawResultSchema.pipe(
  Schema.fieldsAssign({
    interpretation: clinicalInterpretationSchema,
    risk: Schema.optional(neonatalBilirubinRiskSchema),
    requiresSerumConfirmation: Schema.optional(Schema.Boolean),
  }),
);

export type NeonatalBilirubinResult = typeof neonatalBilirubinResultSchema.Type;

export type SbpGaBucket = NonNullable<NeonatalBilirubinResult["gaBucket"]>;

export type TherapyChartInput = typeof aapChartInput.Type | typeof sbpChartInput.Type;
export type NeonatalBilirubinChartInput = { protocol: "bhutani" } | TherapyChartInput;

const thresholdMapSchema = Schema.Record(Schema.String, Schema.Finite);
const bhutaniPercentilePointSchema = neonatalBilirubinBhutaniThresholdsSchema.pipe(
  Schema.fieldsAssign({
    hour: Schema.Finite.check(Schema.isInt()),
  }),
);

export type ThresholdMap = typeof thresholdMapSchema.Type;
export type BhutaniPercentilePoint = typeof bhutaniPercentilePointSchema.Type;

export const neonatalBilirubinChartSchema = Schema.Union([
  Schema.Struct({
    operation: Schema.Literal("chart"),
    protocol: Schema.Literals(["aap", "sbp"]),
    phototherapy: thresholdMapSchema,
    exchange: thresholdMapSchema,
    risk: Schema.optional(neonatalBilirubinRiskSchema),
  }),
  Schema.Struct({
    operation: Schema.Literal("chart"),
    protocol: Schema.Literal("bhutani"),
    bhutaniData: Schema.Array(bhutaniPercentilePointSchema).pipe(Schema.mutable),
    applicability: Schema.String,
  }),
]);

const chartOperation = { operation: Schema.Literal("chart") };
export const neonatalBilirubinRequestSchema = Schema.Union([
  neonatalBilirubinInputSchema,
  aapChartInput.pipe(Schema.fieldsAssign(chartOperation)),
  sbpChartInput.pipe(Schema.fieldsAssign(chartOperation)),
  Schema.Struct({ protocol: Schema.Literal("bhutani"), ...chartOperation }),
]);
