import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "gold-abe",
  name: "DPOC · Classificação GOLD ABE",
  category: "respiratory-oxygenation",
  description:
    "Classificação ABE por exacerbações e sintomas com grau espirométrico GOLD opcional.",
  version: "1.0.0",
  references: [
    "GOLD. Global Strategy for Prevention, Diagnosis and Management of COPD, 2026.",
    "Ministério da Saúde. PCDT da Doença Pulmonar Obstrutiva Crônica, 2025.",
  ],
  tags: ["DPOC", "COPD", "GOLD", "ABE", "mMRC", "CAT", "CAAT", "espirometria"],
};
