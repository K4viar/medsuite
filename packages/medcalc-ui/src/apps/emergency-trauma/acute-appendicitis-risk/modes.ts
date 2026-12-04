import { createSuiteMode } from "@medsuite/medcalc-core/shared/clinical/index";

import Mode0Component from "./modes/alvarado-apendicite/App";
import { metadata as mode0Metadata } from "@medsuite/medcalc-core/apps/emergency-trauma/acute-appendicitis-risk/modes/alvarado-apendicite/metadata";
import Mode1Component from "./modes/appendicitis-risk/App";
import { metadata as mode1Metadata } from "@medsuite/medcalc-core/apps/emergency-trauma/acute-appendicitis-risk/modes/appendicitis-risk/metadata";

export const suiteModes = [
  createSuiteMode(mode0Metadata, Mode0Component),
  createSuiteMode(mode1Metadata, Mode1Component),
] as const;
