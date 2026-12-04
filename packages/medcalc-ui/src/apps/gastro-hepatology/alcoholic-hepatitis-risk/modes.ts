import { createSuiteMode } from "@medsuite/medcalc-core/shared/clinical/index";

import Mode0Component from "./modes/maddrey-hepatopatia-alcoolica/App";
import { metadata as mode0Metadata } from "@medsuite/medcalc-core/apps/gastro-hepatology/alcoholic-hepatitis-risk/modes/maddrey-hepatopatia-alcoolica/metadata";
import Mode1Component from "./modes/modelo-de-risco-de-lille/App";
import { metadata as mode1Metadata } from "@medsuite/medcalc-core/apps/gastro-hepatology/alcoholic-hepatitis-risk/modes/modelo-de-risco-de-lille/metadata";

export const suiteModes = [
  createSuiteMode(mode0Metadata, Mode0Component),
  createSuiteMode(mode1Metadata, Mode1Component),
] as const;
