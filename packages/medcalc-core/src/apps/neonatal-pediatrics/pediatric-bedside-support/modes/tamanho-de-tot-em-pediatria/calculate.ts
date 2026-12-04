import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { pediatricEtTubeResultSchema, type PediatricEtTubeInput } from "./schema";

export function evaluatePediatricEtTube(
  input: PediatricEtTubeInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "tamanho-de-tot-em-pediatria",
    input,
    pediatricEtTubeResultSchema,
    options,
  );
}
