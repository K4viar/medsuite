import { createSuiteMode } from "@medsuite/medcalc-core/shared/clinical/index";

import Mode0Component from "./modes/gest-calc/App";
import { metadata as mode0Metadata } from "@medsuite/medcalc-core/apps/obstetrics-fetal/pregnancy-dating-biometry/modes/gest-calc/metadata";
import Mode1Component from "./modes/fetal-biometry/App";
import { metadata as mode1Metadata } from "@medsuite/medcalc-core/apps/obstetrics-fetal/pregnancy-dating-biometry/modes/fetal-biometry/metadata";

export const suiteModes = [
  createSuiteMode(mode0Metadata, Mode0Component),
  createSuiteMode(mode1Metadata, Mode1Component),
] as const;
