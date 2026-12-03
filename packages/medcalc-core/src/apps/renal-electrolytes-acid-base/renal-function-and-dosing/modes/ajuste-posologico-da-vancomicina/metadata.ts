import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "ajuste-posologico-da-vancomicina",
  name: "Ajuste posológico da vancomicina",
  category: "renal-electrolytes-acid-base",
  description:
    "Projeção proporcional adulta por AUC24 confiável, com escopo e validação farmacocinética explícitos",
  version: "2.1.0",
  references: [
    "Rybak MJ, et al. Am J Health Syst Pharm. 2020;77(11):835-864. https://pubmed.ncbi.nlm.nih.gov/32191793/",
    "Sanford Guide. Vanco AUC24 Explained. https://www.sanfordguide.com/vanco-auc24-explained/",
    "SES-MT. Monitoramento terapêutico da vancomicina. https://www.saude.mt.gov.br/storage/files/8lMuuma1rlODS0kyXgWuAhBnhm6Z6xSL4j4rezuP.pdf",
  ],
  tags: [
    "vancomicina",
    "auc",
    "auc/mic",
    "ajuste posológico",
    "mrsa",
    "monitoramento terapêutico",
    "whitebook",
  ],
};
