import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/framingham-risco-de-doenca-cardiovascular/metadata";
import { metadata as memberMetadata1 } from "./modes/friedewald-ldl-colesterol/metadata";

import { metadata as memberMetadata2 } from "./modes/sampson-nih-ldl/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1, memberMetadata2];

export const metadata: CalculatorMetadata = {
  id: "cardiovascular-risk-lipids",
  name: "Risco cardiovascular e lipídios",
  category: "cardiovascular",
  description:
    "Risco cardiovascular por Framingham e estimativas de LDL-C por Friedewald ou Sampson-NIH.",
  version: "1.2.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "Framingham",
    "Friedewald",
    "LDL",
    "colesterol",
    "risco cardiovascular",
  ]),
};
