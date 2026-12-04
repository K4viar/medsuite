import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";
import { fetalBiometryResultSchema, type FetalBiometryInput } from "./schema";

type MeasurementInputs = Pick<FetalBiometryInput, "measurements">;

export function evaluateFetalBiometry(
  input: FetalBiometryInput | MeasurementInputs,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator("fetal-biometry", input, fetalBiometryResultSchema, options);
}
