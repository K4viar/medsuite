import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/maddrey-hepatopatia-alcoolica/metadata";
import { metadata as memberMetadata1 } from "./modes/modelo-de-risco-de-lille/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1];

export const metadata: CalculatorMetadata = {
  id: "alcoholic-hepatitis-risk",
  name: "Hepatite associada ao álcool",
  category: "gastro-hepatology",
  description: "Suite para gravidade inicial por mDF e resposta ao corticoide por Lille D4/D7.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "Maddrey",
    "Lille",
    "hepatite alcoólica",
    "hepatopatia alcoólica",
  ]),
};
