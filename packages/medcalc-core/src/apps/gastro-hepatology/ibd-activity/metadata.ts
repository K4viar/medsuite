import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/atividade-da-doenca-de-crohn-cdai/metadata";
import { metadata as memberMetadata1 } from "./modes/harvey-bradshaw-para-doenca-de-crohn/metadata";
import { metadata as memberMetadata2 } from "./modes/mayo-completo-para-ucu/metadata";
import { metadata as memberMetadata3 } from "./modes/gravidade-endoscopica-da-colite-ulcerativa-uceis/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1, memberMetadata2, memberMetadata3];

export const metadata: CalculatorMetadata = {
  id: "ibd-activity",
  name: "Atividade de DII",
  category: "gastro-hepatology",
  description:
    "Suite para atividade de doença inflamatória intestinal em Crohn e retocolite ulcerativa.",
  version: "1.0.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "CDAI",
    "Harvey-Bradshaw",
    "Mayo",
    "UCEIS",
    "Crohn",
    "retocolite",
    "DII",
  ]),
};
