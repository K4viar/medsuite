import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { sanFranciscoSyncopeResultSchema, type SanFranciscoSyncopeInput } from "./schema";

export function evaluateSanFranciscoSyncope(
  input: SanFranciscoSyncopeInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "san-francisco-sincope",
    input,
    sanFranciscoSyncopeResultSchema,
    options,
  );
}
