import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as barthel } from "./modes/barthel-index/metadata";
import { metadata as katz } from "./modes/katz-adl/metadata";
import { metadata as memberMetadata0 } from "./modes/performance-ecog/metadata";
import { metadata as memberMetadata1 } from "./modes/performance-karnofsky-kps/metadata";
import { metadata as memberMetadata2 } from "./modes/lawton/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1, memberMetadata2, barthel, katz];

export const metadata: CalculatorMetadata = {
  id: "functional-performance-status",
  name: "Performance e funcionalidade",
  category: "functional-palliative",
  description:
    "Reúne ECOG, KPS-BR, Lawton-Brody, Barthel e Katz para avaliar desempenho e funcionalidade.",
  version: "1.2.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, ["ECOG", "Karnofsky", "KPS", "Lawton", "performance"]),
};
