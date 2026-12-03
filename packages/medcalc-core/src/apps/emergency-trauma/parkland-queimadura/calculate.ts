import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { parklandResultSchema, type ParklandInput } from "./schema";

export function evaluateParkland(input: ParklandInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("parkland-queimadura", input, parklandResultSchema, options);
}
