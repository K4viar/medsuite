import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/qtc/metadata";
import { metadata as memberMetadata1 } from "./modes/risco-de-arritmia-ventricular/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1];

export const metadata: CalculatorMetadata = {
  id: "qtc-arrhythmia-risk",
  name: "QTc e risco de prolongamento",
  category: "cardiovascular",
  description: "Cálculo do QTc e escore de Tisdale para risco de prolongamento importante do QTc.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, ["QTc", "Tisdale", "arritmia ventricular", "torsades"]),
};
