import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "modelo-de-risco-de-lille",
  name: "Modelo de Risco de Lille",
  category: "gastro-hepatology",
  description: "Estima resposta ao corticoide na hepatite associada ao álcool grave no D4 ou D7",
  version: "2.1.0",
  references: [
    "Louvet A, et al. Hepatology. 2007;45(6):1348-1354. doi:10.1002/hep.21607.",
    "Garcia-Saenz-de-Sicilia M et al. Am J Gastroenterol. 2017;112(2):306-315. doi:10.1038/ajg.2016.539.",
    "Portaria GM/MS nº 8.041/2025, republicada em 21 jan 2026, art. 129.",
    "ACG Clinical Guideline: Alcohol-Associated Liver Disease. Am J Gastroenterol. 2024;119:30-54.",
  ],
  tags: [
    "lille",
    "modelo de risco de lille",
    "hepatite alcoólica",
    "corticoide",
    "bilirrubina",
    "whitebook",
  ],
};
