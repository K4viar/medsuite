import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { harveyBradshawResultSchema, type HarveyBradshawInput } from "./schema";

export function evaluateHarveyBradshaw(
  input: HarveyBradshawInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "harvey-bradshaw-para-doenca-de-crohn",
    input,
    harveyBradshawResultSchema,
    options,
  );
}
