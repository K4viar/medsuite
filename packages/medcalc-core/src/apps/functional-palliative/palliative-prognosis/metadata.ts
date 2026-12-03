import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/prognostico-paliativo-pap/metadata";
import { metadata as memberMetadata1 } from "./modes/prognostico-paliativo-ppi/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1];

export const metadata: CalculatorMetadata = {
  id: "palliative-prognosis",
  name: "Prognóstico paliativo",
  category: "functional-palliative",
  description: "Suite para prognóstico paliativo por PaP e PPI.",
  version: "1.0.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, ["PaP", "PPI", "paliativo", "prognóstico paliativo"]),
};
