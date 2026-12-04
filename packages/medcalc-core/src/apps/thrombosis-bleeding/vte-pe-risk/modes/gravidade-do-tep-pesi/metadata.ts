import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "gravidade-do-tep-pesi",
  name: "Gravidade do TEP (PESI)",
  category: "thrombosis-bleeding",
  description: "Pulmonary Embolism Severity Index para estratificação de risco em TEP agudo",
  version: "1.2.0",
  references: [
    "Aujesky D, et al. Am J Respir Crit Care Med. 2005;172(8):1041-1046, Table 2. DOI: 10.1164/rccm.200506-862OC",
    "2026 AHA/ACC Multisociety Guideline for Acute Pulmonary Embolism. DOI: 10.1016/j.jacc.2025.11.005",
  ],
  tags: [
    "pesi",
    "gravidade do tep",
    "embolismo pulmonar",
    "pulmonary embolism severity index",
    "tep",
    "whitebook",
  ],
};
