import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/alvarado-apendicite/metadata";
import { metadata as memberMetadata1 } from "./modes/appendicitis-risk/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1];

export const metadata: CalculatorMetadata = {
  id: "acute-appendicitis-risk",
  name: "Apendicite aguda",
  category: "emergency-trauma",
  description:
    "Suite de apoio à estratificação clínica da suspeita de apendicite aguda; não substitui avaliação e imagem indicadas.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, ["Alvarado", "AIR", "appendicitis", "apendicite"]),
};
