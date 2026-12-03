import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/conversao-de-opioides/metadata";
import { metadata as memberMetadata1 } from "./modes/conversao-de-benzodiazepinicos/metadata";
import { metadata as memberMetadata2 } from "./modes/conversao-de-corticoides/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1, memberMetadata2];

export const metadata: CalculatorMetadata = {
  id: "drug-conversions",
  name: "Conversões farmacológicas",
  category: "pharmacology-dosing-conversions",
  description: "Suite para conversões entre opioides, benzodiazepínicos e corticoides.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "opioides",
    "benzodiazepínicos",
    "corticoides",
    "equivalência",
    "conversão",
  ]),
};
