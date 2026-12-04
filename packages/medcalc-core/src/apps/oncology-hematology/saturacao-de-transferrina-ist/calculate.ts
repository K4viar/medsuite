import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { transferrinSaturationResultSchema, type TransferrinSaturationInput } from "./schema";

export function evaluateTransferrinSaturation(
  input: TransferrinSaturationInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "saturacao-de-transferrina-ist",
    input,
    transferrinSaturationResultSchema,
    options,
  );
}
