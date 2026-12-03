import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/bisap-mortalidade-de-pancreatite/metadata";
import { metadata as memberMetadata1 } from "./modes/ranson-pancreatite/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1];

export const metadata: CalculatorMetadata = {
  id: "acute-pancreatitis-risk",
  name: "Pancreatite aguda",
  category: "gastro-hepatology",
  description:
    "Suite adulta de estratificação prognóstica em pancreatite aguda, com tempos e limitações explícitos.",
  version: "2.0.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, ["BISAP", "Ranson", "pancreatite"]),
};
