import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { ropeResultSchema, type RopeInput } from "./schema";

export function evaluateRope(input: RopeInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "risco-de-embolia-paradoxal-rope",
    input,
    ropeResultSchema,
    options,
  );
}
