import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "friedewald-ldl-colesterol",
  name: "LDL-C por Friedewald",
  category: "cardiovascular",
  description:
    "Estimativa histórica de LDL-C por Friedewald, com limitações e método atual preferencial explicitados",
  version: "1.2.0",
  references: [
    "Friedewald WT, Levy RI, Fredrickson DS. Clin Chem. 1972;18(6):499-502. DOI: 10.1093/clinchem/18.6.499",
    "Martin SS, et al. JAMA. 2013;310(19):2061-2068. DOI: 10.1001/jama.2013.280532",
    "Diretriz Brasileira de Dislipidemias e Prevenção da Aterosclerose 2025. DOI: 10.36660/abc.20250640",
    "2026 ACC/AHA Multisociety Guideline on the Management of Dyslipidemia. DOI: 10.1016/j.jacc.2025.11.016",
  ],
  tags: [
    "friedewald",
    "ldl colesterol",
    "ldl-c",
    "colesterol",
    "lipidograma",
    "cardiologia",
    "whitebook",
  ],
};
