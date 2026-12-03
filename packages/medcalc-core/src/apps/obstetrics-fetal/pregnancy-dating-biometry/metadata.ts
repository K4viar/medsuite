import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/gest-calc/metadata";
import { metadata as memberMetadata1 } from "./modes/fetal-biometry/metadata";

const memberMetadata = [memberMetadata0, memberMetadata1];

export const metadata: CalculatorMetadata = {
  id: "pregnancy-dating-biometry",
  name: "Gestação: datação e biometria",
  category: "obstetrics-fetal",
  description: "Suite para datação gestacional e biometria fetal.",
  version: "1.0.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "gest-calc",
    "DPP",
    "idade gestacional",
    "biometria fetal",
    "fetal biometry",
  ]),
};
