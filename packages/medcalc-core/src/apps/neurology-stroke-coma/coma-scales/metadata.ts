import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/gcs/metadata";
import { metadata as memberMetadata1 } from "./modes/glasgow-com-resposta-pupilar/metadata";
import { metadata as memberMetadata2 } from "./modes/glasgow-pediatrica/metadata";
import { metadata as memberMetadata3 } from "./modes/raimondi-coma/metadata";
import { metadata as memberMetadata4 } from "./modes/coma-four/metadata";

const memberMetadata = [
  memberMetadata0,
  memberMetadata1,
  memberMetadata2,
  memberMetadata3,
  memberMetadata4,
];

export const metadata: CalculatorMetadata = {
  id: "coma-scales",
  name: "Escalas de coma",
  category: "neurology-stroke-coma",
  description:
    "GCS, GCS-P, Glasgow pediátrica, Raimondi e FOUR com população, componentes NT e limites explícitos.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "Glasgow",
    "GCS",
    "GCS-P",
    "FOUR",
    "Raimondi",
    "coma pediátrico",
  ]),
};
