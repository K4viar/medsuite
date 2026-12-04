import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/lee/metadata";
import { metadata as memberMetadata1 } from "./modes/lee-vasc/metadata";
import { metadata as memberMetadata2 } from "./modes/risco-cardiaco-de-goldman/metadata";
import { metadata as memberMetadata3 } from "./modes/risco-cardiaco-de-detsky/metadata";
import { metadata as memberMetadata4 } from "./modes/euroscore-ii-european-system-for-cardiac-operative-risk-evaluation/metadata";

const memberMetadata = [
  memberMetadata0,
  memberMetadata1,
  memberMetadata2,
  memberMetadata3,
  memberMetadata4,
];

export const metadata: CalculatorMetadata = {
  id: "perioperative-cardiac-risk",
  name: "Risco cardíaco perioperatório",
  category: "perioperative-anesthesia",
  description: "Suite para risco cardíaco perioperatório e risco em cirurgia cardíaca.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "Lee",
    "RCRI",
    "Lee-Vasc",
    "Goldman",
    "Detsky",
    "EuroSCORE II",
    "perioperatório",
  ]),
};
