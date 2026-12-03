import type { ClinicalInterpretation } from "./result";

export type EvaluatedClinicalResult<TRawResult> = TRawResult & {
  interpretation: ClinicalInterpretation;
};

export type ClinicalEvaluation<TResult> =
  | { ok: true; value: TResult }
  | { ok: false; reason: string; fieldErrors?: Record<string, string> };
