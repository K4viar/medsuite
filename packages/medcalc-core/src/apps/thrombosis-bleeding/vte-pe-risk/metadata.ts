import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata1 } from "./modes/vte-diagnostic/metadata";
import { metadata as memberMetadata2 } from "./modes/gravidade-do-tep-pesi/metadata";
import { metadata as memberMetadata3 } from "./modes/pesi-simplificado-gravidade-do-tep/metadata";
import { metadata as memberMetadata4 } from "./modes/padua/metadata";
import { metadata as memberMetadata5 } from "./modes/caprini-risco-de-tvp/metadata";
import { metadata as memberMetadata6 } from "./modes/khorana-risco-de-tev/metadata";

import { metadata as revisedGeneva } from "./modes/revised-geneva/metadata";

const memberMetadata = [
  memberMetadata1,
  revisedGeneva,
  memberMetadata2,
  memberMetadata3,
  memberMetadata4,
  memberMetadata5,
  memberMetadata6,
];

export const metadata: CalculatorMetadata = {
  id: "vte-pe-risk",
  name: "TEV/TEP",
  category: "thrombosis-bleeding",
  description: "Suite para diagnóstico, gravidade e profilaxia em TEV e TEP.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "TEP",
    "EP",
    "TVP",
    "TEV",
    "Wells",
    "PERC",
    "PESI",
    "sPESI",
    "Padua",
    "Caprini",
    "Khorana",
  ]),
};
