import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

export const qtcInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  qtMs: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(100)).check(
    Schema.isLessThanOrEqualTo(800),
  ),
  qrsDurationMs: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
  rhythmContext: Schema.Literals(["regular-unpaced", "irregular-or-ventricular-paced"]),
  sex: Schema.Literals(["male", "female"]),
  heartRate: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(Schema.isLessThanOrEqualTo(250)),
  ),
  rrMs: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(240)).check(Schema.isLessThanOrEqualTo(3000)),
  ),
}).check(
  Schema.makeFilter((input) =>
    (input.heartRate === undefined) !== (input.rrMs === undefined)
      ? undefined
      : { path: ["heartRate"], issue: "Informe frequência cardíaca ou intervalo RR, não ambos." },
  ),
);

export type QtcInput = typeof qtcInputSchema.Type;

export const qtcFormulaResultSchema = Schema.Struct({
  bazett: Schema.Finite,
  fridericia: Schema.Finite,
  framingham: Schema.Finite,
  hodges: Schema.Finite,
});

export const qtcRawResultSchema = Schema.Struct({
  rrSeconds: Schema.Finite,
  heartRate: Schema.Finite,
  formulas: qtcFormulaResultSchema,
  primaryFormula: Schema.Literals(["bazett", "framingham"]),
  correctionStrategy: Schema.Literals([
    "bazett-standard-rate",
    "framingham-linear-outside-standard-rate",
  ]),
  primaryQtc: Schema.Finite,
  primaryQtcBeforeDisplayRounding: Schema.Finite,
  brazilianUpperLimitMs: Schema.Finite,
  ahaUpperLimitMs: Schema.Finite,
  category: Schema.Literals([
    "short",
    "at-or-below-brazilian-upper-limit",
    "above-brazilian-upper-limit",
    "marked-prolongation",
  ]),
});

export type QtcFormulaResult = typeof qtcFormulaResultSchema.Type;
export type QtcRawResult = typeof qtcRawResultSchema.Type;

export const qtcResultSchema = qtcRawResultSchema.pipe(
  Schema.fieldsAssign({
    interpretation: clinicalInterpretationSchema,
  }),
);

export type QtcResult = typeof qtcResultSchema.Type;
