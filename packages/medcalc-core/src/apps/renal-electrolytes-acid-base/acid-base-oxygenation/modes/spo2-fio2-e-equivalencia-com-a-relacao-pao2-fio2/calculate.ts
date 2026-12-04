import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { spo2Fio2ResultSchema, type Spo2Fio2Input } from "./schema";

export function evaluateSpo2Fio2(input: Spo2Fio2Input, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "spo2-fio2-e-equivalencia-com-a-relacao-pao2-fio2",
    input,
    spo2Fio2ResultSchema,
    options,
  );
}
