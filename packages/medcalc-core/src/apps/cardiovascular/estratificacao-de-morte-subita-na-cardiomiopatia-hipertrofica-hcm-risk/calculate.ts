import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { hcmRiskScdResultSchema, type HcmRiskScdInput } from "./schema";

export function evaluateHcmRiskScd(input: HcmRiskScdInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "estratificacao-de-morte-subita-na-cardiomiopatia-hipertrofica-hcm-risk",
    input,
    hcmRiskScdResultSchema,
    options,
  );
}
