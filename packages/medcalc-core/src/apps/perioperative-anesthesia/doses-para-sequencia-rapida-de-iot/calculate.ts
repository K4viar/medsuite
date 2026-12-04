import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { rsiDosingResultSchema, type RsiDosingInput } from "./schema";

export function evaluateRsiDosing(input: RsiDosingInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "doses-para-sequencia-rapida-de-iot",
    input,
    rsiDosingResultSchema,
    options,
  );
}
