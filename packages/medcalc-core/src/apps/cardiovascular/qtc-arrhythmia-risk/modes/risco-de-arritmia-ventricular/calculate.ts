import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import {
  ventricularArrhythmiaRiskResultSchema,
  type VentricularArrhythmiaRiskInput,
} from "./schema";

export function evaluateVentricularArrhythmiaRisk(
  input: VentricularArrhythmiaRiskInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "risco-de-arritmia-ventricular",
    input,
    ventricularArrhythmiaRiskResultSchema,
    options,
  );
}
