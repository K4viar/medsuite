import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "mayo-completo-para-ucu",
  name: "Escore de Mayo Completo para RCU",
  category: "gastro-hepatology",
  description: "Soma os quatro subescores do Mayo completo para atividade da retocolite ulcerativa",
  version: "1.2.0",
  references: [
    "Ministério da Saúde. PCDT de Retocolite Ulcerativa. Portaria Conjunta SAES/SECTICS/MS nº 9/2024; anexo alterado em 18/06/2025.",
    "Baima JP, et al. Second Brazilian Consensus on the Management of Ulcerative Colitis in Adults. Arq Gastroenterol. 2022;59(Suppl 1):51-84.",
    "Schroeder KW, Tremaine WJ, Ilstrup DM. N Engl J Med. 1987;317(26):1625-1629. doi:10.1056/NEJM198712243172603.",
    "FDA. Ulcerative Colitis: Developing Drugs for Treatment. Draft Guidance for Industry. 2022.",
    "Yanai H, et al. ECCO-ESGAR-ESP-IBUS Guideline on Diagnostics and Monitoring of IBD: Part 2. J Crohns Colitis. 2025;19(7):jjaf107. DOI:10.1093/ecco-jcc/jjaf107.",
  ],
  tags: [
    "mayo completo",
    "escore de mayo completo para rcu",
    "mayo score",
    "retocolite ulcerativa",
    "colite ulcerativa",
    "ucu",
    "whitebook",
  ],
};
