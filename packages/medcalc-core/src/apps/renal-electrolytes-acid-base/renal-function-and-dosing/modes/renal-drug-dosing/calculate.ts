import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { renalDrugDosingResultSchema, type RenalDrugDosingInput } from "./schema";

export function evaluateRenalDrugDosing(
  input: RenalDrugDosingInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator("renal-drug-dosing", input, renalDrugDosingResultSchema, options);
}
