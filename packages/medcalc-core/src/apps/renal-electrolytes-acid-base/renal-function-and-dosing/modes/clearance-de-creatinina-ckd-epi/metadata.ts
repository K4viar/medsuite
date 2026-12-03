import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "clearance-de-creatinina-ckd-epi",
  name: "CKD-EPI 2021",
  category: "renal-electrolytes-acid-base",
  description: "eTFG adulta pela equação CKD-EPI 2021 baseada em creatinina, sem raça",
  version: "2.0.0",
  references: [
    "Inker LA, et al. N Engl J Med. 2021;385(19):1737-1749. https://pubmed.ncbi.nlm.nih.gov/34554658/",
    "KDIGO 2024 Clinical Practice Guideline for CKD. https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf",
    "Ministério da Saúde. PCDT da DRC, 2024. https://www.gov.br/saude/pt-br/assuntos/pcdt/e/estrategias-para-atenuar-a-progressao-da-doenca-renal-cronica",
    "UK Kidney Association. Pregnancy and Renal Disease, 2019. https://www.ukkidney.org/health-professionals/guidelines/pregnancy-and-renal-disease",
  ],
  tags: [
    "ckd-epi",
    "clearance de creatinina",
    "egfr",
    "etfg",
    "creatinina",
    "função renal",
    "whitebook",
  ],
};
