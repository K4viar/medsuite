import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/gravidade-da-dermatite-atopica-scorad/metadata";
import { metadata as memberMetadata1 } from "./modes/gravidade-da-psoriase-pasi/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1];

export const metadata: CalculatorMetadata = {
  id: "dermatology-severity",
  name: "Gravidade dermatológica",
  category: "rheumatology-dermatology",
  description: "Suite para gravidade de dermatite atópica e psoríase.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, ["SCORAD", "PASI", "dermatite atópica", "psoríase"]),
};
