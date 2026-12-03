import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "gravidade-endoscopica-da-colite-ulcerativa-uceis",
  name: "Índice de Gravidade Endoscópica da Colite Ulcerativa (UCEIS)",
  category: "gastro-hepatology",
  description: "Calcula UCEIS por padrão vascular, sangramento e erosões/úlceras",
  version: "1.2.0",
  references: [
    "Ministério da Saúde. PCDT de Retocolite Ulcerativa. Portaria Conjunta SAES/SECTICS/MS nº 9/2024; anexo alterado em 18/06/2025.",
    "Baima JP, et al. Second Brazilian Consensus on the Management of Ulcerative Colitis in Adults. Arq Gastroenterol. 2022;59(Suppl 1):51-84.",
    "Travis SPL, et al. Gut. 2012;61(4):535-542. DOI:10.1136/gutjnl-2011-300486.",
    "Travis SPL, et al. Gastroenterology. 2013;145(5):987-995. DOI:10.1053/j.gastro.2013.07.024.",
    "Yanai H, et al. ECCO-ESGAR-ESP-IBUS Guideline on Diagnostics and Monitoring of IBD: Part 2. J Crohns Colitis. 2025;19(7):jjaf107. DOI:10.1093/ecco-jcc/jjaf107.",
  ],
  tags: ["uceis", "colite ulcerativa", "gravidade endoscópica", "endoscopia", "whitebook"],
};
