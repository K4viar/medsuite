import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { urineProteinCreatinineResultSchema, type UrineProteinCreatinineInput } from "./schema";

export function evaluateUrineProteinCreatinine(
  input: UrineProteinCreatinineInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "relacao-proteina-creatinina-urinaria-amostra-isolada",
    input,
    urineProteinCreatinineResultSchema,
    options,
  );
}
