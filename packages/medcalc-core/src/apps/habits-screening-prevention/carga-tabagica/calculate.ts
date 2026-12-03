import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { cargaTabagicaResultSchema, type CargaTabagicaInput } from "./schema";

export function evaluateCargaTabagica(
  input: CargaTabagicaInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator("carga-tabagica", input, cargaTabagicaResultSchema, options);
}
