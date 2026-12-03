import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "graduacao-na-angina-de-peito-ccs",
  name: "Graduação CCS da angina",
  category: "cardiovascular",
  description:
    "Classificação funcional da angina pela Canadian Cardiovascular Society, com contexto clínico atual",
  version: "1.1.0",
  references: [
    "Campeau L. Circulation. 1976;54(3):522-523. PMID: 947585",
    "Diretriz de Síndrome Coronariana Crônica – 2025. DOI: 10.36660/abc.20250619",
    "2024 ESC Guidelines for the management of chronic coronary syndromes. DOI: 10.1093/eurheartj/ehae177",
    "2023 AHA/ACC Guideline for Chronic Coronary Disease. DOI: 10.1016/j.jacc.2023.04.003",
  ],
  tags: [
    "ccs",
    "angina",
    "dor torácica",
    "cardiologia",
    "canadian cardiovascular society",
    "whitebook",
  ],
};
