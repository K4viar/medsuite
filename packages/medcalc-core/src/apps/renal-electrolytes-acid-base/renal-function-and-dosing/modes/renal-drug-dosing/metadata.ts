import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "renal-drug-dosing",
  name: "Cockcroft–Gault e dose renal",
  category: "renal-electrolytes-acid-base",
  description:
    "eTFG não indexada, Cockcroft–Gault e pesos corporais para interpretar a fonte de ajuste renal",
  version: "2.0.0",
  references: [
    "Cockcroft DW, Gault MH. Nephron. 1976;16(1):31-41. https://pubmed.ncbi.nlm.nih.gov/1244564/",
    "Devine BJ. Drug Intell Clin Pharm. 1974;8:650-655. DOI: 10.1177/106002807400801104",
    "Winter MA, et al. Pharmacotherapy. 2012;32:604-612. https://pubmed.ncbi.nlm.nih.gov/22576791/",
    "Du Bois D, Du Bois EF. Arch Intern Med. 1916;17:863-871. https://doi.org/10.1001/archinte.1916.00080130010002",
    "NIDDK. Determining Drug Dosing in Adults with CKD, reviewed October 2024. https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/ckd-drug-dosing-providers",
    "KDIGO 2024 Clinical Practice Guideline for CKD. https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf",
    "National Kidney Foundation. Cockcroft-Gault Equation for Estimating Creatinine Clearance. https://www.kidney.org/professionals/kdoqi/cockcroft-gault-equation-estimating-creatinine-clearance",
    "Ministério da Saúde. PCDT da DRC, 2024. https://www.gov.br/saude/pt-br/assuntos/pcdt/e/estrategias-para-atenuar-a-progressao-da-doenca-renal-cronica",
  ],
  tags: [
    "renal",
    "dose",
    "cockcroft-gault",
    "clearance de creatinina",
    "clearance de creatinina cockcroft-gault",
    "peso ideal",
    "peso ideal pela altura",
    "bsa",
    "superfície corporal",
    "prescrição",
  ],
};
