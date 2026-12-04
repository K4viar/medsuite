import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "maddrey-hepatopatia-alcoolica",
  name: "Escore de Maddrey (Hepatopatia Alcoólica)",
  category: "gastro-hepatology",
  description:
    "Calcula a função discriminante de Maddrey modificada (mDF) com TP controle laboratorial",
  version: "1.1.0",
  references: [
    "Maddrey WC et al. Gastroenterology. 1978;75(2):193-199. doi:10.1016/0016-5085(78)90401-8.",
    "Carithers RL Jr et al. Ann Intern Med. 1989;110(9):685-690. doi:10.7326/0003-4819-110-9-685.",
    "Portaria GM/MS nº 8.041/2025, republicada em 21 jan 2026, art. 129.",
    "ACG Clinical Guideline: Alcohol-Associated Liver Disease. Am J Gastroenterol. 2024;119:30-54.",
  ],
  tags: [
    "maddrey",
    "hepatite alcoólica",
    "hepatopatia alcoólica",
    "bilirrubina",
    "tempo de protrombina",
    "whitebook",
  ],
};
