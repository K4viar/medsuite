import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { fagerstromResultSchema, type FagerstromInput } from "./schema";

export function evaluateFagerstrom(input: FagerstromInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("teste-de-fagerstrom", input, fagerstromResultSchema, options);
}
