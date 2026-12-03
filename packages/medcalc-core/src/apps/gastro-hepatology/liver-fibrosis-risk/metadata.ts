import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/fib-4/metadata";
import { metadata as memberMetadata1 } from "./modes/fibrose-da-doenca-hepatica-gordurosa-nao-alcoolica/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1];

export const metadata: CalculatorMetadata = {
  id: "liver-fibrosis-risk",
  name: "Fibrose hepática",
  category: "gastro-hepatology",
  description: "FIB-4 por via clínica e NFS histórico para estratificação não invasiva de fibrose.",
  version: "2.0.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "FIB-4",
    "NAFLD",
    "DHGNA",
    "MASLD",
    "MASH",
    "DHEM",
    "fibrose hepática",
  ]),
};
