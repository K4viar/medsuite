import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "clearance-de-creatinina-mdrd",
  name: "MDRD histórica",
  category: "renal-electrolytes-acid-base",
  description:
    "Comparação histórica pela MDRD IDMS no ramo sem multiplicador racial; não indicada para eTFG atual",
  version: "2.0.1",
  references: [
    "Levey AS, et al. Ann Intern Med. 2006;145(4):247-254. https://pubmed.ncbi.nlm.nih.gov/16908915/",
    "Levey AS, et al. Clin Chem. 2007;53(4):766-772. https://pubmed.ncbi.nlm.nih.gov/17332152/",
    "NIDDK. Previous eGFR Equations for Reference. https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/glomerular-filtration-rate-equations/adults/previous",
    "KDIGO 2024 Clinical Practice Guideline for CKD. https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf",
    "Ministério da Saúde. PCDT da DRC, 2024. https://www.gov.br/saude/pt-br/assuntos/pcdt/e/estrategias-para-atenuar-a-progressao-da-doenca-renal-cronica",
  ],
  tags: [
    "mdrd",
    "clearance de creatinina",
    "egfr",
    "etfg",
    "creatinina",
    "função renal",
    "whitebook",
  ],
};
