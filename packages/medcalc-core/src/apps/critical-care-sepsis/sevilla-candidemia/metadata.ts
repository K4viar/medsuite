import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "sevilla-candidemia",
  name: "Escore de Sevilla",
  category: "critical-care-sepsis",
  description:
    "Faixas históricas de risco de candidíase invasiva em paciente crítico não neutropênico",
  version: "1.2.0",
  references: [
    "Garnacho-Montero J, León Gil C. Farm Hosp. 2005;29(4):283-289. DOI: 10.1016/S1130-6343(05)73677-1.",
    "Hernández Sierra B, et al. Med Intensiva. 2009;33(3):144-147. PMID: 19406088.",
    "Cortés JA, et al. Braz J Infect Dis. 2025;29:104495. DOI: 10.1016/j.bjid.2024.104495.",
    "American Thoracic Society. Official guideline on preventive and empirical therapy for invasive candidiasis. DOI: 10.1164/rccm.202410-2045ST.",
  ],
  tags: ["sevilla", "seville", "candidemia", "candidíase invasiva", "candida", "uti", "whitebook"],
};
