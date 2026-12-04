import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "hipertermia-maligna",
  name: "Hipertermia Maligna",
  category: "perioperative-anesthesia",
  description:
    "Aplica a escala clínica de Larach como apoio retrospectivo à probabilidade de uma crise perioperatória de hipertermia maligna",
  version: "1.1.0",
  references: [
    "Larach MG, et al. Anesthesiology. 1994;80(4):771-779. doi:10.1097/00000542-199404000-00008.",
    "Riazi S, et al. Nonsyndromic Malignant Hyperthermia Susceptibility. GeneReviews. Updated 2025 Aug 7. https://www.ncbi.nlm.nih.gov/books/NBK1146/table/mhs.T.criteria_used_in_the_clinical_grad/",
    "Rosenberg H, et al. Malignant hyperthermia: a review. Orphanet J Rare Dis. 2015;10:93. https://doi.org/10.1186/s13023-015-0310-1.",
    "Sociedade de Anestesiologia de Minas Gerais (SAMG). Diretrizes para o tratamento da crise de hipertermia maligna (tradução/adaptação, 2023). https://samg.org.br/wp-content/uploads/2023/05/HM_diagnosticar_conduzir.pdf",
    "Sociedade Brasileira de Anestesiologia (SBA). Hotline Hipertermia Maligna (atendimento emergencial 24 h). https://www.sbahq.org/hotline-hipertermia-maligna/",
    "European Malignant Hyperthermia Group. Recognising and managing a malignant hyperthermia crisis (v2024). https://www.emhg.org/recommendations-1/2024/11/4/recognising-and-managing-a-malignant-hyperthermia-crisis-v2024",
    "Malignant Hyperthermia Association of the United States (MHAUS). Dantrolene: actual versus ideal weight (current recommendation). https://www.mhaus.org/faqs/do-i-use-actual-weight-or-ideal-weight-to-calculate-dantrolene-dosing/",
  ],
  tags: [
    "hipertermia maligna",
    "larach",
    "malignant hyperthermia",
    "dantroleno",
    "anestesia",
    "whitebook",
  ],
};
