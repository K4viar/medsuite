import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "harvey-bradshaw-para-doenca-de-crohn",
  name: "Índice Harvey-Bradshaw para Doença de Crohn",
  category: "gastro-hepatology",
  description: "Calcula índice Harvey-Bradshaw de atividade clínica na doença de Crohn",
  version: "1.1.0",
  references: [
    "Ministério da Saúde. PCDT da Doença de Crohn. Portaria Conjunta SAES/SCTIE nº 51/2026, quadro 1, seções 3.4 e 6.2.",
    "Harvey RF, Bradshaw JM. Lancet. 1980;1(8167):514. DOI:10.1016/S0140-6736(80)92767-1.",
    "Del Hoyo J, et al. J Med Internet Res. 2018;20(11):e11602. DOI:10.2196/11602.",
    "Yanai H, et al. ECCO-ESGAR-ESP-IBUS Guideline on Diagnostics and Monitoring of IBD: Part 2. J Crohns Colitis. 2025;19(7):jjaf107. DOI:10.1093/ecco-jcc/jjaf107.",
  ],
  tags: ["harvey bradshaw", "hbi", "crohn", "doença de crohn", "whitebook"],
};
