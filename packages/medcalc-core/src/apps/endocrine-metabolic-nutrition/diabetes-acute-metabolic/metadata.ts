import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/gravidade-da-cetoacidose-diabetica/metadata";
import { metadata as memberMetadata1 } from "./modes/glicemia-media-estimada-pela-hba1c/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1];

export const metadata: CalculatorMetadata = {
  id: "diabetes-acute-metabolic",
  name: "Diabetes/metabolismo agudo",
  category: "endocrine-metabolic-nutrition",
  description:
    "Suite para gravidade inicial da DKA adulta (consenso internacional 2024) e estimativa glicêmica pela HbA1c.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "DKA",
    "CAD",
    "cetoacidose diabética",
    "HbA1c",
    "glicemia média estimada",
  ]),
};
