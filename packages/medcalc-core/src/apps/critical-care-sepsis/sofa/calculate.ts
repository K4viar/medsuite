import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { sofaResultSchema, type SofaInput } from "./schema";

export function evaluateSofa(input: SofaInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("sofa", input, sofaResultSchema, options);
}
