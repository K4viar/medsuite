import { createSuiteMode } from "@medsuite/medcalc-core/shared/clinical/index";

import Mode0Component from "./modes/rass-agitacao-sedacao/App";
import { metadata as mode0Metadata } from "@medsuite/medcalc-core/apps/critical-care-sepsis/sedation-delirium/modes/rass-agitacao-sedacao/metadata";
import Mode1Component from "./modes/sas-agitacao-sedacao/App";
import { metadata as mode1Metadata } from "@medsuite/medcalc-core/apps/critical-care-sepsis/sedation-delirium/modes/sas-agitacao-sedacao/metadata";
import Mode2Component from "./modes/ramsay-sedacao/App";
import { metadata as mode2Metadata } from "@medsuite/medcalc-core/apps/critical-care-sepsis/sedation-delirium/modes/ramsay-sedacao/metadata";
import Mode3Component from "./modes/cam-icu-delirium/App";
import { metadata as mode3Metadata } from "@medsuite/medcalc-core/apps/critical-care-sepsis/sedation-delirium/modes/cam-icu-delirium/metadata";

export const suiteModes = [
  createSuiteMode(mode0Metadata, Mode0Component),
  createSuiteMode(mode1Metadata, Mode1Component),
  createSuiteMode(mode2Metadata, Mode2Component),
  createSuiteMode(mode3Metadata, Mode3Component),
] as const;
