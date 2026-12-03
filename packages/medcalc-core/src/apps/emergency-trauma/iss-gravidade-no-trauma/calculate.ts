import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { issResultSchema, type IssInput } from "./schema";

export function evaluateIss(input: IssInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("iss-gravidade-no-trauma", input, issResultSchema, options);
}
