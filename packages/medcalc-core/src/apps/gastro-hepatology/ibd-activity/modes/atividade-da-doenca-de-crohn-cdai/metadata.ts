import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata = {
  id: "atividade-da-doenca-de-crohn-cdai",
  name: "Índice de Atividade da Doença de Crohn (CDAI)",
  category: "gastro-hepatology",
  description: "Calcula o CDAI clássico em adultos com definições operacionais dos oito domínios",
  version: "1.1.1",
  references: [
    "Best WR, et al. Gastroenterology. 1976;70(3):439-444.",
    "FDA. Crohn’s Disease: Clinical Trial Endpoints. Draft guidance. 2022, tabela 1.",
    "FDA. Adalimumabe, bula americana, ensaios em adultos com doença de Crohn.",
    "Feuerstein JD, et al. Gastroenterology. 2021;160(7):2496-2508, tabela 1. DOI:10.1053/j.gastro.2021.04.022.",
    "Yanai H, et al. ECCO-ESGAR-ESP-IBUS Guideline on Diagnostics and Monitoring of IBD: Part 2. J Crohns Colitis. 2025;19(7):jjaf107. DOI:10.1093/ecco-jcc/jjaf107.",
  ],
  tags: ["cdai", "crohn disease activity index", "doença de crohn", "atividade crohn", "whitebook"],
} satisfies CalculatorMetadata;
