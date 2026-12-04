import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";
import {
  neonatalBilirubinChartSchema,
  neonatalBilirubinResultSchema,
  type NeonatalBilirubinChartInput,
  type NeonatalBilirubinInput,
} from "./schema";

export function evaluateNeonatalBilirubin(
  input: NeonatalBilirubinInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "neonatal-bilirubin",
    input,
    neonatalBilirubinResultSchema,
    options,
  );
}

export function loadNeonatalBilirubinChart(
  input: NeonatalBilirubinChartInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "neonatal-bilirubin",
    { operation: "chart", ...input },
    neonatalBilirubinChartSchema,
    options,
  );
}
