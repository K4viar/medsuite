import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { pao2Fio2ResultSchema, type Pao2Fio2Input } from "./schema";

export function evaluatePao2Fio2(input: Pao2Fio2Input, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("relacao-pao2-fio2-ards", input, pao2Fio2ResultSchema, options);
}
