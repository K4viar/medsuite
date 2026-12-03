import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "framingham-risco-de-doenca-cardiovascular",
  name: "Escore de Framingham",
  category: "cardiovascular",
  description:
    "Estima risco histórico de doença cardiovascular geral em 10 anos pelo modelo Framingham 2008",
  version: "1.1.0",
  references: [
    "D’Agostino RB Sr, et al. Circulation. 2008;117(6):743-753. DOI: 10.1161/CIRCULATIONAHA.107.699579",
    "Diretriz Brasileira de Dislipidemias e Prevenção da Aterosclerose 2025. DOI: 10.36660/abc.20250640",
    "2026 ACC/AHA Multisociety Guideline on the Management of Dyslipidemia. DOI: 10.1016/j.jacc.2025.11.016",
  ],
  tags: ["framingham", "risco cardiovascular", "cvd", "prevenção primária", "whitebook"],
};
