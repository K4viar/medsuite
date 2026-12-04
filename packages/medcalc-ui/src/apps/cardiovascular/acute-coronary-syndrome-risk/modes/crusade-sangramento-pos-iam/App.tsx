import type { CalculatorAppProps } from "../../../../../registry/contracts";
import {
  CalculatorCanvas,
  SimpleCalculatorApp,
} from "../../../../../shared/components/calculator/index";

import { evaluateCrusade } from "@medsuite/medcalc-core/apps/cardiovascular/acute-coronary-syndrome-risk/modes/crusade-sangramento-pos-iam/calculate";
import {
  parseInput,
  crusadeFields,
} from "@medsuite/medcalc-presentation/forms/crusade-sangramento-pos-iam";

export default function App({ meta }: CalculatorAppProps) {
  return (
    <CalculatorCanvas>
      <SimpleCalculatorApp
        meta={meta}
        fields={crusadeFields}
        parseInput={parseInput}
        evaluateAsync={evaluateCrusade}
        inputTitle="Variáveis de apresentação"
        inputSubtitle="Risco de sangramento maior intra-hospitalar em IAM sem supra."
      />
    </CalculatorCanvas>
  );
}
