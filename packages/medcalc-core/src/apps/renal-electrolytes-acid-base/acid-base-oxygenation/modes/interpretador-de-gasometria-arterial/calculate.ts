import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { abgInterpreterResultSchema, type AbgInterpreterInput } from "./schema";

export function evaluateAbgInterpreter(
  input: AbgInterpreterInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "interpretador-de-gasometria-arterial",
    input,
    abgInterpreterResultSchema,
    options,
  );
}
