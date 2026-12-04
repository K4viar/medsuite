import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "raimondi-coma",
  name: "Escala de Raimondi (coma)",
  category: "neurology-stroke-coma",
  description: "Children’s Coma Score de Raimondi para TCE fechado em crianças de 1 a 36 meses",
  version: "1.2.0",
  references: ["Raimondi AJ, Hirschauer J. Childs Brain. 1984;11(1):12-35. DOI: 10.1159/000120157"],
  tags: [
    "escala de raimondi coma",
    "raimondi",
    "children coma score",
    "coma pediátrico",
    "trauma pediátrico",
    "uso pediátrico",
    "whitebook",
  ],
};
