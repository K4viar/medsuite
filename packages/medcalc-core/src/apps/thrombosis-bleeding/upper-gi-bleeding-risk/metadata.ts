import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/aims65/metadata";
import { metadata as memberMetadata1 } from "./modes/upper-gi-bleed/metadata";
import { metadata as memberMetadata2 } from "./modes/rockall-hda/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1, memberMetadata2];

export const metadata: CalculatorMetadata = {
  id: "upper-gi-bleeding-risk",
  name: "Sangramento digestivo alto",
  category: "thrombosis-bleeding",
  description: "Suite para estratificação de risco em sangramento digestivo alto.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "AIMS65",
    "Rockall",
    "Blatchford",
    "Glasgow-Blatchford",
    "sangramento digestivo alto",
    "HDA",
  ]),
};
