import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/clearance-de-creatinina-ckd-epi/metadata";
import { metadata as memberMetadata1 } from "./modes/clearance-de-creatinina-mdrd/metadata";
import { metadata as memberMetadata2 } from "./modes/renal-drug-dosing/metadata";
import { metadata as memberMetadata3 } from "./modes/ajuste-posologico-da-vancomicina/metadata";

import { metadata as kdigoAki } from "./modes/kdigo-aki/metadata";

import { metadata as kdigoCkd } from "./modes/kdigo-ckd/metadata";

const memberMetadata = [
  memberMetadata0,
  memberMetadata1,
  memberMetadata2,
  memberMetadata3,
  kdigoAki,
  kdigoCkd,
];

export const metadata: CalculatorMetadata = {
  id: "renal-function-and-dosing",
  name: "Função renal e dose",
  category: "renal-electrolytes-acid-base",
  description: "Estimativa da TFGe, estadiamento de LRA e DRC, e apoio a ajustes de dose renal.",
  version: "2.0.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "CKD-EPI",
    "MDRD",
    "clearance",
    "eGFR",
    "dose renal",
    "vancomicina",
  ]),
};
