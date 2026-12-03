import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { mdrdResultSchema, type MdrdInput } from "./schema";

export function evaluateMdrd(input: MdrdInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("clearance-de-creatinina-mdrd", input, mdrdResultSchema, options);
}
