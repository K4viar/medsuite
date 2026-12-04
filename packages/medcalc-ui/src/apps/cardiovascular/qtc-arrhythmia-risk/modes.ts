import { createSuiteMode } from "@medsuite/medcalc-core/shared/clinical/index";

import Mode0Component from "./modes/qtc/App";
import { metadata as mode0Metadata } from "@medsuite/medcalc-core/apps/cardiovascular/qtc-arrhythmia-risk/modes/qtc/metadata";
import Mode1Component from "./modes/risco-de-arritmia-ventricular/App";
import { metadata as mode1Metadata } from "@medsuite/medcalc-core/apps/cardiovascular/qtc-arrhythmia-risk/modes/risco-de-arritmia-ventricular/metadata";

export const suiteModes = [
  createSuiteMode(mode0Metadata, Mode0Component),
  createSuiteMode(mode1Metadata, Mode1Component),
] as const;
