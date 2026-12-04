import type { CalculatorAppProps } from "../../../registry/contracts";
import { LeanQuestionnaireApp } from "../../../shared/components/calculator/LeanQuestionnaireApp";

import { evaluatePhq9 } from "@medsuite/medcalc-core/apps/habits-screening-prevention/phq-9/calculate";
import { parseInput } from "@medsuite/medcalc-presentation/forms/phq-9";

export default function App({ meta }: CalculatorAppProps) {
  return (
    <LeanQuestionnaireApp
      meta={meta}
      evaluateAsync={evaluatePhq9}
      parseInput={parseInput}
      inputSubtitle="Para adultos. Informe a frequência dos sintomas nas últimas duas semanas."
    />
  );
}
