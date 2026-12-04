import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { testosteroneResultSchema, type TestosteroneInput } from "./schema";

export function evaluateTestosterone(input: TestosteroneInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "testosterona-livre-e-biodisponivel",
    input,
    testosteroneResultSchema,
    options,
  );
}
