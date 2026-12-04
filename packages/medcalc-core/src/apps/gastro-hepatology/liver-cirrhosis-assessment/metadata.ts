import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/child-pugh-cirrose/metadata";
import { metadata as memberMetadata1 } from "./modes/meld-meld-na-cirrose/metadata";
import { metadata as memberMetadata2 } from "./modes/gradiente-de-abumina-soro-ascite-gasa/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1, memberMetadata2];

export const metadata: CalculatorMetadata = {
  id: "liver-cirrhosis-assessment",
  name: "Cirrose",
  category: "gastro-hepatology",
  description: "Suite com Child-Pugh, MELD 3.0/MELD-Na e GASA para avaliação de cirrose e ascite.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "Child-Pugh",
    "MELD",
    "MELD 3.0",
    "MELD-Na",
    "GASA",
    "SAAG",
    "cirrose",
    "ascite",
  ]),
};
