import { createSuiteMode } from "@medsuite/medcalc-core/shared/clinical/index";

import Mode0Component from "./modes/tokuhashi/App";
import { metadata as mode0Metadata } from "@medsuite/medcalc-core/apps/oncology-hematology/spine-metastasis-prognosis/modes/tokuhashi/metadata";
import Mode1Component from "./modes/tomita/App";
import { metadata as mode1Metadata } from "@medsuite/medcalc-core/apps/oncology-hematology/spine-metastasis-prognosis/modes/tomita/metadata";

export const suiteModes = [
  createSuiteMode(mode0Metadata, Mode0Component),
  createSuiteMode(mode1Metadata, Mode1Component),
] as const;
