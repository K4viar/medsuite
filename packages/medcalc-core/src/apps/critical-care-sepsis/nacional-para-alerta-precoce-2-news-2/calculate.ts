import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { news2ResultSchema, type News2Input } from "./schema";

export function evaluateNews2(input: News2Input, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "nacional-para-alerta-precoce-2-news-2",
    input,
    news2ResultSchema,
    options,
  );
}
