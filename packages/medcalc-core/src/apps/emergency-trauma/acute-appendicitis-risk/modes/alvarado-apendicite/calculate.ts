import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { alvaradoResultSchema, type AlvaradoInput } from "./schema";

export function evaluateAlvarado(input: AlvaradoInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("alvarado-apendicite", input, alvaradoResultSchema, options);
}
