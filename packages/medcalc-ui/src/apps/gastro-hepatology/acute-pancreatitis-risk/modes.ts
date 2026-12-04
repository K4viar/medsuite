import { createSuiteMode } from "@medsuite/medcalc-core/shared/clinical/index";

import Mode0Component from "./modes/bisap-mortalidade-de-pancreatite/App";
import { metadata as mode0Metadata } from "@medsuite/medcalc-core/apps/gastro-hepatology/acute-pancreatitis-risk/modes/bisap-mortalidade-de-pancreatite/metadata";
import Mode1Component from "./modes/ranson-pancreatite/App";
import { metadata as mode1Metadata } from "@medsuite/medcalc-core/apps/gastro-hepatology/acute-pancreatitis-risk/modes/ranson-pancreatite/metadata";

export const suiteModes = [
  createSuiteMode(mode0Metadata, Mode0Component),
  createSuiteMode(mode1Metadata, Mode1Component),
] as const;
