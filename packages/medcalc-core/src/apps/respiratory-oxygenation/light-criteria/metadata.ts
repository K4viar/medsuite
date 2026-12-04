import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "light-criteria",
  name: "Critérios de Light",
  category: "respiratory-oxygenation",
  description:
    "Classificação de exsudato ou transudato no derrame pleural e avaliação de gradientes.",
  version: "1.0.0",
  references: [
    "Light RW et al. Ann Intern Med. 1972;77:507–513.",
    "British Thoracic Society Guideline for Pleural Disease. Thorax. 2023;78(Suppl 3):s1–s42.",
    "INCA. Rotinas em Cirurgia Torácica. 2ª ed. 2017.",
    "Bielsa S et al. Respirology. 2012;17:721–726.",
  ],
  tags: ["Light", "derrame pleural", "exsudato", "transudato", "LDH pleural", "pseudoexsudato"],
};
