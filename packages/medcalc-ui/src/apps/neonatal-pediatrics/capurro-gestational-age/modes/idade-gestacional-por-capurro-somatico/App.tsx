import {
  getLeanCalculatorSpec,
  type ClinicalEvaluateOptions,
} from "@medsuite/medcalc-core/shared/clinical/index";
import type { CalculatorAppProps } from "../../../../../registry/contracts";

import { CapurroForm } from "../CapurroForm";
import { evaluateCapurroSomatic } from "@medsuite/medcalc-core/apps/neonatal-pediatrics/capurro-gestational-age/modes/idade-gestacional-por-capurro-somatico/calculate";
import { metadata } from "@medsuite/medcalc-core/apps/neonatal-pediatrics/capurro-gestational-age/modes/idade-gestacional-por-capurro-somatico/metadata";
import {
  capurroSomaticFormFromSchema,
  parseInput,
} from "@medsuite/medcalc-presentation/forms/idade-gestacional-por-capurro-somatico";

async function loadCapurroSomaticForm(options?: ClinicalEvaluateOptions) {
  const descriptor = await getLeanCalculatorSpec(metadata.id, options);
  return capurroSomaticFormFromSchema(descriptor?.inputSchema);
}

export default function App({ meta }: CalculatorAppProps) {
  return (
    <CapurroForm
      meta={meta}
      inputTitle="Achados somáticos"
      loadDefinition={loadCapurroSomaticForm}
      parseInput={parseInput}
      evaluate={evaluateCapurroSomatic}
    />
  );
}
