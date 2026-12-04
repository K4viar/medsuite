import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { phenytoinLevelResultSchema, type PhenytoinLevelInput } from "./schema";

export function evaluatePhenytoinLevel(
  input: PhenytoinLevelInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "nivel-serico-total-de-fenitoina",
    input,
    phenytoinLevelResultSchema,
    options,
  );
}
