import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata = {
  id: "gravidade-da-psoriase-pasi",
  name: "Gravidade da Psoríase (PASI)",
  category: "rheumatology-dermatology",
  description: "Calcula Psoriasis Area and Severity Index por quatro regiões corporais",
  version: "1.1.2",
  references: [
    "Fredriksson T, Pettersson U. Dermatologica. 1978;157(4):238-244. DOI:10.1159/000250839.",
    "DermNet NZ. PASI score. https://dermnetnz.org/topics/pasi-score",
    "CADTH. Validity of Outcome Measures: Psoriasis Area and Severity Index. https://www.ncbi.nlm.nih.gov/books/NBK518586/",
    "European Medicines Agency. Guideline on clinical investigation of medicinal products indicated for the treatment of psoriasis. https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-clinical-investigation-medicinal-products-indicated-treatment-psoriasis_en.pdf",
    "Brasil. Ministério da Saúde. Protocolo Clínico e Diretrizes Terapêuticas da Psoríase. Portaria Conjunta SAES/SCTIE nº 18, de 14 de outubro de 2021; anexo alterado em 18 de junho de 2025. https://www.gov.br/saude/pt-br/assuntos/pcdt/p/psoriase.",
    "Finlay AY, Gibson SL. Error in the original description of the psoriasis area and severity index. Br J Dermatol. 1998;139(3):534. DOI:10.1046/j.1365-2133.1998.02425.x. https://pubmed.ncbi.nlm.nih.gov/9767307/",
  ],
  tags: ["pasi", "psoríase", "psoriasis area severity index", "gravidade psoríase", "whitebook"],
} satisfies CalculatorMetadata;
