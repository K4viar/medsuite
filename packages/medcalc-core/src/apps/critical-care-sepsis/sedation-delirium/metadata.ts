import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/rass-agitacao-sedacao/metadata";
import { metadata as memberMetadata1 } from "./modes/sas-agitacao-sedacao/metadata";
import { metadata as memberMetadata2 } from "./modes/ramsay-sedacao/metadata";
import { metadata as memberMetadata3 } from "./modes/cam-icu-delirium/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1, memberMetadata2, memberMetadata3];

export const metadata: CalculatorMetadata = {
  id: "sedation-delirium",
  name: "Sedação e delirium",
  category: "critical-care-sepsis",
  description: "Suite para escalas de sedação, agitação e delirium em terapia intensiva.",
  version: "1.1.1",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "RASS",
    "SAS",
    "Ramsay",
    "CAM-ICU",
    "delirium",
    "sedação",
  ]),
};
