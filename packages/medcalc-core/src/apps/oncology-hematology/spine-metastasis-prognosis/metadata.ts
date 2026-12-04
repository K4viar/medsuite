import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/tokuhashi/metadata";
import { metadata as memberMetadata1 } from "./modes/tomita/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1];

export const metadata: CalculatorMetadata = {
  id: "spine-metastasis-prognosis",
  name: "Metástase vertebral",
  category: "oncology-hematology",
  description:
    "Suite histórica de prognóstico em metástases vertebrais; não substitui decisão multidisciplinar.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, ["Tokuhashi", "Tomita", "metástase vertebral", "coluna"]),
};
