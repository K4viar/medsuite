import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/pediatric-fluids/metadata";
import { metadata as memberMetadata1 } from "./modes/tamanho-de-tot-em-pediatria/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1];

export const metadata: CalculatorMetadata = {
  id: "pediatric-bedside-support",
  name: "Suporte pediátrico de beira-leito",
  category: "neonatal-pediatrics",
  description: "Suite para suporte pediátrico com fluidos e tamanho de tubo orotraqueal.",
  version: "1.1.2",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "fluidos pediátricos",
    "TOT",
    "tubo orotraqueal",
    "pediatria",
  ]),
};
