import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { vteDiagnosticResultSchema, type VteDiagnosticInput } from "./schema";

export function evaluateVteDiagnostic(
  input: VteDiagnosticInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator("vte-diagnostic", input, vteDiagnosticResultSchema, options);
}
