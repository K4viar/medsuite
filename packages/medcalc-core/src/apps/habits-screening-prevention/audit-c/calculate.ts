import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { auditCResultSchema, type AuditCInput } from "./schema";

export function evaluateAuditC(input: AuditCInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("audit-c", input, auditCResultSchema, options);
}
