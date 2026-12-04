import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const capriniRiskBandSchema = Schema.Literals(["very-low", "low", "moderate", "high"]);

export const capriniInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(18)),
  bmi: Schema.Finite.check(Schema.isGreaterThan(0)),
  indexProcedure: Schema.Literals([
    "none",
    "under45",
    "exact45",
    "over45",
    "over120",
    "jointReplacement",
  ]).check(
    Schema.makeFilter((value) =>
      value !== "exact45"
        ? undefined
        : "Cronin especifica menos de 45 ou mais de 45 minutos. Para exatamente 45 minutos, consulte o protocolo institucional.",
    ),
  ),
  pastMajorSurgeryWithinMonth: Schema.Boolean,
  swollenLegs: Schema.Boolean,
  varicoseVeins: Schema.Boolean,
  pregnantOrPostpartum: Schema.Boolean,
  estrogenTherapy: Schema.Boolean,
  obstetricComplicationHistory: Schema.Boolean,
  recentSeriousInfection: Schema.Boolean,
  lungDiagnosisCount: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
  hivInfection: Schema.Boolean,
  recentMi: Schema.Boolean,
  recentOrTreatedHeartFailure: Schema.Boolean,
  inflammatoryBowelDisease: Schema.Boolean,
  mobility: Schema.Literals(["unrestricted", "under72", "atLeast72"]),
  smokingWithinMonth: Schema.Boolean,
  insulinDiabetes: Schema.Boolean,
  chemotherapy: Schema.Boolean,
  bloodTransfusion: Schema.Boolean,
  malignancyEpisodeCount: Schema.Finite.check(Schema.isInt()).check(
    Schema.isGreaterThanOrEqualTo(0),
  ),
  immobilizingCast: Schema.Boolean,
  centralVenousAccess: Schema.Boolean,
  vteEventCount: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
  familyHistoryVte: Schema.Boolean,
  geneticThrombophiliaCount: Schema.Finite.check(Schema.isInt()).check(
    Schema.isGreaterThanOrEqualTo(0),
  ),
  acquiredThrombophiliaCount: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(
      Schema.isLessThanOrEqualTo(1, {
        message:
          "A fonte não define a soma de duas ou mais trombofilias adquiridas distintas. Consulte o protocolo institucional.",
      }),
    ),
  recentStroke: Schema.Boolean,
  arthroplastyCount: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
  hipPelvisLegFracture: Schema.Boolean,
  majorTrauma: Schema.Boolean,
  acuteSpinalCordInjury: Schema.Boolean,
}).check(
  Schema.makeFilter((input) => {
    const issues: Schema.FilterIssue[] = [];
    if (input.indexProcedure === "jointReplacement" && input.arthroplastyCount === 0)
      issues.push({
        path: ["arthroplastyCount"],
        issue: "inclua a artroplastia atual na contagem.",
      });

    return issues;
  }),
);

export const capriniResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    riskBand: capriniRiskBandSchema,
  }),
);

export type CapriniInput = typeof capriniInputSchema.Type;
export type CapriniResult = typeof capriniResultSchema.Type;
