import type { CalculatorAppProps } from "../../../../../registry/contracts";
import {
  CalculatorCanvas,
  SimpleCalculatorApp,
  useLeanFormOptions,
} from "../../../../../shared/components/calculator/index";

import { evaluateTimiStemi } from "@medsuite/medcalc-core/apps/cardiovascular/acute-coronary-syndrome-risk/modes/timi-no-iam-com-supra/calculate";
import { parseInput, fields } from "@medsuite/medcalc-presentation/forms/timi-no-iam-com-supra";

export default function App({ meta }: CalculatorAppProps) {
  const displayFields = useLeanFormOptions(meta.id, fields);

  return (
    <CalculatorCanvas>
      <SimpleCalculatorApp
        meta={meta}
        fields={displayFields}
        parseInput={parseInput}
        evaluateAsync={evaluateTimiStemi}
        inputTitle="Critérios TIMI"
        inputSubtitle="IAM com supra de ST."
      />
    </CalculatorCanvas>
  );
}
