import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "conversao-de-corticoides",
  name: "Conversão de corticoides",
  category: "pharmacology-dosing-conversions",
  description: "Doses anti-inflamatórias equivalentes entre glicocorticoides sistêmicos",
  version: "1.2.1",
  references: [
    "Ministério da Saúde. Amamentação e uso de drogas: tabela de equivalência anti-inflamatória de glicocorticoides.",
    "DailyMed. Dexamethasone tablets: equivalent milligram dosage table.",
  ],
  tags: [
    "corticoide",
    "glicocorticoide",
    "prednisona",
    "hidrocortisona",
    "dexametasona",
    "equivalência",
    "whitebook",
  ],
};
