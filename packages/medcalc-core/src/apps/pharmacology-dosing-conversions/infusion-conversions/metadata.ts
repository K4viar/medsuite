import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/conversao-de-gotas-min-para-ml-h/metadata";
import { metadata as memberMetadata1 } from "./modes/conversao-entre-mcg-kg-min-e-ml-h/metadata";
import { metadata as memberMetadata2 } from "./modes/infusao-bi-mg-kg-hour/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1, memberMetadata2];

export const metadata: CalculatorMetadata = {
  id: "infusion-conversions",
  name: "Conversões de infusão",
  category: "pharmacology-dosing-conversions",
  description: "Suite para conversões de infusão, gotas, mL/h e dose por peso.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, ["gotas/min", "mL/h", "mcg/kg/min", "mg/kg/h", "infusão"]),
};
