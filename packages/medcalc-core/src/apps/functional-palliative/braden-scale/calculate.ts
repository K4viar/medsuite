import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { bradenScaleResultSchema, type BradenScaleInput } from "./schema";

export function evaluateBradenScale(input: BradenScaleInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("braden-scale", input, bradenScaleResultSchema, options);
}
