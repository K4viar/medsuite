import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/curb-65/metadata";
import { metadata as memberMetadata1 } from "./modes/pneumonia-disposition/metadata";
import { metadata as memberMetadata2 } from "./modes/cpis-pneumonia-hospitalar/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1, memberMetadata2];

export const metadata: CalculatorMetadata = {
  id: "pneumonia-severity",
  name: "Pneumonia",
  category: "respiratory-oxygenation",
  description: "Suite para gravidade e disposição da PAC e CPIS legado na suspeita de PAV.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, ["CURB-65", "CRB-65", "PSI", "PORT", "CPIS", "pneumonia"]),
};
