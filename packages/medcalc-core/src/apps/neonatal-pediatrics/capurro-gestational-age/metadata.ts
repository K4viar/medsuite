import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/idade-gestacional-por-capurro-somatico/metadata";
import { metadata as memberMetadata1 } from "./modes/ig-por-capurro-neurologico/metadata";

import { metadata as memberMetadata2 } from "./modes/new-ballard-score/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1, memberMetadata2];

export const metadata: CalculatorMetadata = {
  id: "capurro-gestational-age",
  name: "Capurro e New Ballard",
  category: "neonatal-pediatrics",
  description:
    "Estimativa de idade gestacional neonatal por Capurro somático ou neurológico e New Ballard.",
  version: "1.2.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "Capurro",
    "idade gestacional",
    "IG",
    "somático",
    "neurológico",
  ]),
};
