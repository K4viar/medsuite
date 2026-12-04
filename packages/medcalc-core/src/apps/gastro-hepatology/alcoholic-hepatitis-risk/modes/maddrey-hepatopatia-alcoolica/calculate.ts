import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { maddreyResultSchema, type MaddreyInput } from "./schema";

export function evaluateMaddrey(input: MaddreyInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "maddrey-hepatopatia-alcoolica",
    input,
    maddreyResultSchema,
    options,
  );
}
