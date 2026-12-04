import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { ironDeficitResultSchema, type IronDeficitInput } from "./schema";

export function evaluateIronDeficit(input: IronDeficitInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "deficit-de-ferro-corporal",
    input,
    ironDeficitResultSchema,
    options,
  );
}
