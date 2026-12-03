import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "apache-ii",
  name: "Escore APACHE-II",
  category: "critical-care-sepsis",
  description:
    "Calcula o escore bruto APACHE-II com os piores valores das primeiras 24 h de UTI adulta",
  version: "2.1.1",
  references: [
    "Istituto Superiore di Sanità. SPIN-UTI 2022–2023. Allegato 3: APACHE 2 Score.",
    "Knaus WA, Draper EA, Wagner DP, Zimmerman JE. APACHE II: a severity of disease classification system. Crit Care Med. 1985;13(10):818-829. doi:10.1097/00003246-198510000-00009. PMID:3928249.",
    "Ministério da Saúde/Conitec. Diretrizes Brasileiras para diagnóstico e tratamento das intoxicações por agrotóxicos, capítulo 2. Portaria nº 79/2018; Anexo 2C.",
    "Ministério da Saúde. Manual de Cuidados Paliativos. 2ª ed. 2023.",
    "IDSA. 2024 Guideline Update on Complicated Intra-abdominal Infections: Risk Assessment.",
  ],
  tags: [
    "apache ii",
    "apache-ii",
    "escore apache-ii",
    "uti",
    "gravidade",
    "critical care",
    "whitebook",
  ],
};
