import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "coma-four",
  name: "Escala de Coma FOUR",
  category: "neurology-stroke-coma",
  description:
    "FOUR 0–16 por olhos, motor, tronco e respiração; intubação explícita e total suprimido com NT",
  version: "1.1.1",
  references: [
    "Wijdicks EFM, et al. Ann Neurol. 2005;58(4):585-593. DOI: 10.1002/ana.20611",
    "Neurocritical Care Society. ENLS 5.0: Approach to the Patient with Coma, 2025.",
    "Hospital Geral de Fortaleza. A Árvore dos (novos) Intensivistas 2, 2025.",
  ],
  tags: ["four", "coma", "neurologia", "tronco encefálico", "respiração", "whitebook"],
};
