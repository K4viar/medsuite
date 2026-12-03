import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const meld3FormulaVariantSchema = Schema.Literals(["adolescent", "adult"]);
export const sntLaboratoryBandSchema = Schema.Literals([
  "below-listing-minimum",
  "three-month",
  "one-month",
  "seven-day",
]);

export const meldInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(12))
    .check(Schema.isLessThanOrEqualTo(120)),
  registeredBeforeAge18: Schema.Boolean,
  sex: Schema.optional(Schema.Literals(["male", "female"])),
  creatinineMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(20),
  ),
  bilirubinMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(80),
  ),
  inr: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(15),
  ),
  sodiumMmolL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(100)).check(
    Schema.isLessThanOrEqualTo(180),
  ),
  albuminGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(8),
  ),
  hasDialysisAtLeastTwiceOrCvvhd24Hours: Schema.Boolean,
}).check(
  Schema.makeFilter((input) => {
    const issues: Schema.FilterIssue[] = [];
    if (input.ageYears < 18 && !input.registeredBeforeAge18) {
      issues.push({
        path: ["registeredBeforeAge18"],
        issue:
          "Candidatos com idade atual menor que 18 anos só podem ter sido inscritos antes dos 18 anos.",
      });
    }
    if (!input.registeredBeforeAge18 && input.sex === undefined) {
      issues.push({
        path: ["sex"],
        issue: "Sexo é obrigatório para a equação adulta do MELD 3.0.",
      });
    }

    return issues;
  }),
);

export const meldResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    meld3Score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(6))
      .check(Schema.isLessThanOrEqualTo(40)),
    meld3AdjustedScore: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(6))
      .check(Schema.isLessThanOrEqualTo(80)),
    meld3FormulaVariant: meld3FormulaVariantSchema,
    brazilianAgeAdjustmentApplied: Schema.Boolean,
    meldScore: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(6))
      .check(Schema.isLessThanOrEqualTo(40)),
    meldNaScore: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(6))
      .check(Schema.isLessThanOrEqualTo(40)),
    sntLaboratoryBand: sntLaboratoryBandSchema,
    sodiumApplied: Schema.Boolean,
  }),
);

export type Meld3FormulaVariant = typeof meld3FormulaVariantSchema.Type;
export type SntLaboratoryBand = typeof sntLaboratoryBandSchema.Type;
export type MeldInput = typeof meldInputSchema.Type;
export type MeldResult = typeof meldResultSchema.Type;
