import { createSuiteMode } from "@medsuite/medcalc-core/shared/clinical/index";

import Barthel from "./modes/barthel-index/App";
import { metadata as barthel } from "@medsuite/medcalc-core/apps/functional-palliative/functional-performance-status/modes/barthel-index/metadata";
import Katz from "./modes/katz-adl/App";
import { metadata as katz } from "@medsuite/medcalc-core/apps/functional-palliative/functional-performance-status/modes/katz-adl/metadata";
import Mode0Component from "./modes/performance-ecog/App";
import { metadata as mode0Metadata } from "@medsuite/medcalc-core/apps/functional-palliative/functional-performance-status/modes/performance-ecog/metadata";
import Mode1Component from "./modes/performance-karnofsky-kps/App";
import { metadata as mode1Metadata } from "@medsuite/medcalc-core/apps/functional-palliative/functional-performance-status/modes/performance-karnofsky-kps/metadata";
import Mode2Component from "./modes/lawton/App";
import { metadata as mode2Metadata } from "@medsuite/medcalc-core/apps/functional-palliative/functional-performance-status/modes/lawton/metadata";

export const suiteModes = [
  createSuiteMode(mode0Metadata, Mode0Component),
  createSuiteMode(mode1Metadata, Mode1Component),
  createSuiteMode(mode2Metadata, Mode2Component),
  createSuiteMode(barthel, Barthel),
  createSuiteMode(katz, Katz),
] as const;
