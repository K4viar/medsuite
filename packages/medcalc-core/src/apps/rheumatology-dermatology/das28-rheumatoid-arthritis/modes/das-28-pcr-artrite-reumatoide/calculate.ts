import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { das28CrpResultSchema, type Das28CrpInput } from "./schema";

export function evaluateDas28Crp(input: Das28CrpInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "das-28-pcr-artrite-reumatoide",
    input,
    das28CrpResultSchema,
    options,
  );
}
