import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "child-pugh-cirrose",
  name: "Escore de Child-Pugh (Cirrose)",
  category: "gastro-hepatology",
  description:
    "Calcula a variante padrão do Child-Pugh com INR e classifica a cirrose em A, B ou C",
  version: "1.2.0",
  references: [
    "Brasil. Ministério da Saúde. PCDT de Hepatite B e Coinfecções, 2023, Quadro 17.",
    "Pugh RNH, et al. Br J Surg. 1973;60(8):646-649. doi:10.1002/bjs.1800600817.",
  ],
  tags: [
    "child-pugh",
    "child pugh",
    "child-turcotte-pugh",
    "ctp",
    "cirrose",
    "hepatologia",
    "ascite",
    "encefalopatia",
    "whitebook",
  ],
};
