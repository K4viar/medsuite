import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { asthmaControlResultSchema, type AsthmaControlInput } from "./schema";

export function evaluateAsthmaControl(
  input: AsthmaControlInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "classificacao-do-controle-da-asma-gina-2025",
    input,
    asthmaControlResultSchema,
    options,
  );
}
