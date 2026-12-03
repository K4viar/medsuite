import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { nafldFibrosisResultSchema, type NafldFibrosisInput } from "./schema";

export function evaluateNafldFibrosis(
  input: NafldFibrosisInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "fibrose-da-doenca-hepatica-gordurosa-nao-alcoolica",
    input,
    nafldFibrosisResultSchema,
    options,
  );
}
