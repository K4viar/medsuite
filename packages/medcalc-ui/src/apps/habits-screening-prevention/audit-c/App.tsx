import type { CalculatorAppProps } from "../../../registry/contracts";
import { LeanQuestionnaireApp } from "../../../shared/components/calculator/LeanQuestionnaireApp";

import { evaluateAuditC } from "@medsuite/medcalc-core/apps/habits-screening-prevention/audit-c/calculate";
import { parseInput } from "@medsuite/medcalc-presentation/forms/audit-c";

export default function App({ meta }: CalculatorAppProps) {
  return (
    <LeanQuestionnaireApp
      meta={meta}
      evaluateAsync={evaluateAuditC}
      parseInput={parseInput}
      inputSubtitle="Informe o consumo nos últimos 12 meses."
    />
  );
}
