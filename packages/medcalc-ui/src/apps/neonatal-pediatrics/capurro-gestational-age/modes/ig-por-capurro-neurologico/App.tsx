import {
  getLeanCalculatorSpec,
  type ClinicalEvaluateOptions,
} from "@medsuite/medcalc-core/shared/clinical/index";
import type { CalculatorAppProps } from "../../../../../registry/contracts";

import { CapurroForm } from "../CapurroForm";
import { evaluateCapurroNeurologic } from "@medsuite/medcalc-core/apps/neonatal-pediatrics/capurro-gestational-age/modes/ig-por-capurro-neurologico/calculate";
import { metadata } from "@medsuite/medcalc-core/apps/neonatal-pediatrics/capurro-gestational-age/modes/ig-por-capurro-neurologico/metadata";
import {
  capurroNeurologicFormFromSchema,
  parseInput,
} from "@medsuite/medcalc-presentation/forms/ig-por-capurro-neurologico";

async function loadCapurroNeurologicForm(options?: ClinicalEvaluateOptions) {
  const descriptor = await getLeanCalculatorSpec(metadata.id, options);
  return capurroNeurologicFormFromSchema(descriptor?.inputSchema);
}

export default function App({ meta }: CalculatorAppProps) {
  return (
    <CapurroForm
      meta={meta}
      inputTitle="Achados somatoneurológicos"
      loadDefinition={loadCapurroNeurologicForm}
      parseInput={parseInput}
      evaluate={evaluateCapurroNeurologic}
    />
  );
}
