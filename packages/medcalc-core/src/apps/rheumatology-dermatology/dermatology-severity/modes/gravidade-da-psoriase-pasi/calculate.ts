import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { pasiResultSchema, type PasiInput } from "./schema";

export function evaluatePasi(input: PasiInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("gravidade-da-psoriase-pasi", input, pasiResultSchema, options);
}
