import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "prognostico-no-mieloma-multiplo-r-iss",
  name: "Prognóstico no Mieloma Múltiplo (R-ISS)",
  category: "oncology-hematology",
  description:
    "Calcula o R-ISS clássico no mieloma múltiplo recém-diagnosticado e contextualiza R2-ISS/risco molecular atual",
  version: "1.1.1",
  references: [
    "Palumbo A, et al. J Clin Oncol. 2015;33(26):2863-2869. DOI: 10.1200/JCO.2015.61.2267",
    "Greipp PR, et al. J Clin Oncol. 2005;23(15):3412-3420. DOI: 10.1200/JCO.2005.04.242 (ISS original)",
    "Brasil. Ministério da Saúde. PCDT do Mieloma Múltiplo, Portaria Conjunta SAES/SCTIE nº 90, de 20/10/2026, seção 3.4, Quadro 2. https://www.gov.br/saude/pt-br/assuntos/pcdt/m/mieloma-multiplo/view",
    "Guedes A, et al. Rev Bras Ortop. 2023;58(3):361-367. DOI: 10.1055/s-0043-1770149",
    "D'Agostino M, et al. J Clin Oncol. 2022;40(29):3406-3418. DOI: 10.1200/JCO.21.02614 (R2-ISS, não calculado)",
    "Avet-Loiseau H, et al. J Clin Oncol. 2025;43(24):2739-2751. DOI: 10.1200/JCO-24-01893 (consenso IMS/IMWG de alto risco, não aplicado)",
  ],
  tags: [
    "r-iss",
    "revised international staging system",
    "prognóstico no mieloma múltiplo r-iss",
    "mieloma múltiplo",
    "beta 2 microglobulina",
    "ldh",
    "whitebook",
  ],
};
