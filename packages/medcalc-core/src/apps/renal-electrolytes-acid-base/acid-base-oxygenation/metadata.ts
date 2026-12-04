import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/acid-base-electrolytes/metadata";
import { metadata as memberMetadata1 } from "./modes/interpretador-de-gasometria-arterial/metadata";
import { metadata as memberMetadata2 } from "./modes/relacao-pao2-fio2-ards/metadata";
import { metadata as memberMetadata3 } from "./modes/spo2-fio2-e-equivalencia-com-a-relacao-pao2-fio2/metadata";
import { metadata as memberMetadata4 } from "./modes/pao2-ideal-pela-idade/metadata";
import { metadata as memberMetadata5 } from "./modes/reposicao-de-bicarbonato/metadata";

const memberMetadata = [
  memberMetadata0,
  memberMetadata1,
  memberMetadata2,
  memberMetadata3,
  memberMetadata4,
  memberMetadata5,
];

export const metadata: CalculatorMetadata = {
  id: "acid-base-oxygenation",
  name: "Ácido-base, eletrólitos e oxigenação",
  category: "renal-electrolytes-acid-base",
  description:
    "Suite para gasometria, eletrólitos, relações de oxigenação e reposição de bicarbonato.",
  version: "2.0.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "gasometria",
    "anion gap",
    "ânion gap",
    "PaO2/FiO2",
    "P/F",
    "SpO2/FiO2",
    "bicarbonato",
  ]),
};
