import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "pesi-simplificado-gravidade-do-tep",
  name: "PESI Simplificado",
  category: "thrombosis-bleeding",
  description: "sPESI para estratificação simplificada de risco em TEP agudo",
  version: "1.1.0",
  references: [
    "Jiménez D, et al. Arch Intern Med. 2010;170(15):1383-1389. DOI: 10.1001/archinternmed.2010.199",
    "2026 AHA/ACC Multisociety Guideline for Acute Pulmonary Embolism. DOI: 10.1016/j.jacc.2025.11.005",
  ],
  tags: [
    "pesi simplificado",
    "spesi",
    "s-pesi",
    "gravidade do tep",
    "embolismo pulmonar",
    "tep",
    "whitebook",
  ],
};
