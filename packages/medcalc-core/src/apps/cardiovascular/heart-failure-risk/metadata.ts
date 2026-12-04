import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/classificacao-funcional-nyha/metadata";
import { metadata as memberMetadata1 } from "./modes/maggic-insuficiencia-cardiaca/metadata";
import { metadata as memberMetadata2 } from "./modes/risco-de-mortalidade-na-ic-gwtg/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1, memberMetadata2];

export const metadata: CalculatorMetadata = {
  id: "heart-failure-risk",
  name: "Insuficiência cardíaca",
  category: "cardiovascular",
  description:
    "Classificação funcional e prognóstico na insuficiência cardíaca, com escopos clínicos distintos.",
  version: "1.1.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "NYHA",
    "MAGGIC",
    "GWTG",
    "insuficiência cardíaca",
    "IC",
  ]),
};
