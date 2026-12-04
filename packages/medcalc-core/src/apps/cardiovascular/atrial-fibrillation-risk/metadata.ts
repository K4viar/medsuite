import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/chads-vasc/metadata";
import { metadata as memberMetadata1 } from "./modes/has-bled/metadata";
import { metadata as memberMetadata2 } from "./modes/chads2-escore/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1, memberMetadata2];

export const metadata: CalculatorMetadata = {
  id: "atrial-fibrillation-risk",
  name: "FA: AVC e sangramento",
  category: "cardiovascular",
  description:
    "Suite para risco tromboembólico pelo CHA₂DS₂-VA/SBC 2025 e risco hemorrágico em fibrilação atrial.",
  version: "1.2.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "CHA2DS2-VASc",
    "CHA₂DS₂-VASc",
    "CHA2DS2-VA",
    "CHA₂DS₂-VA",
    "CHADS",
    "CHADS2",
    "HAS-BLED",
    "FA",
    "fibrilação atrial",
  ]),
};
