import type { CalculatorMetadata } from "../../../registry/contracts";
import {
  collectSuiteReferences,
  collectSuiteTags,
  collectSuiteTools,
} from "../../../shared/clinical/index";

import { metadata as memberMetadata0 } from "./modes/heart-score/metadata";
import { metadata as memberMetadata1 } from "./modes/grace-escore-infarto-do-miocardio/metadata";
import { metadata as memberMetadata2 } from "./modes/timi-no-iam-com-supra/metadata";
import { metadata as memberMetadata3 } from "./modes/timi-no-iam-sem-supra/metadata";
import { metadata as memberMetadata4 } from "./modes/crusade-sangramento-pos-iam/metadata";

const memberMetadata = [
  memberMetadata0,
  memberMetadata1,
  memberMetadata2,
  memberMetadata3,
  memberMetadata4,
];

export const metadata: CalculatorMetadata = {
  id: "acute-coronary-syndrome-risk",
  name: "Síndrome coronariana aguda",
  category: "cardiovascular",
  description: "Suite para dor torácica, prognóstico em SCA e sangramento pós-IAM.",
  version: "1.0.0",
  references: collectSuiteReferences(memberMetadata),
  tools: collectSuiteTools(memberMetadata),
  tags: collectSuiteTags(memberMetadata, [
    "HEART",
    "GRACE",
    "TIMI",
    "IAM",
    "SCA",
    "CRUSADE",
    "NSTEMI",
    "STEMI",
  ]),
};
