import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import {
  bmiApplicabilitySchema,
  bmiGrowthChartSchema,
  bmiUniversalResultSchema,
  type BmiApplicabilityInput,
  type BmiEvaluationRequest,
  type BmiGrowthChartInput,
} from "./schema";

const calculatorId = "bmi-universal";

export function evaluateBmiUniversal(
  input: BmiEvaluationRequest,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(calculatorId, input, bmiUniversalResultSchema, options);
}

export function evaluateBmiApplicability(
  input: BmiApplicabilityInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    calculatorId,
    { ...input, operation: "applicability" },
    bmiApplicabilitySchema,
    options,
  );
}

export function evaluateBmiGrowthChart(
  input: BmiGrowthChartInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    calculatorId,
    { ...input, operation: "chart" },
    bmiGrowthChartSchema,
    options,
  );
}
