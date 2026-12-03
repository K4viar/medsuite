import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/das-28-pcr-artrite-reumatoide/metadata";
import { metadata as memberMetadata1 } from "./modes/das-28-vhs-artrite-reumatoide/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1];

export const metadata: CalculatorMetadata = {
  id: "das28-rheumatoid-arthritis",
  name: "DAS28 Artrite Reumatoide",
  category: "rheumatology-dermatology",
  description: "Suite DAS28 com modos por PCR ou VHS para atividade da artrite reumatoide.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, ["DAS28", "DAS-28", "PCR", "VHS", "artrite reumatoide"]),
};
