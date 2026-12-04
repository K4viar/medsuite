import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "classificacao-do-controle-da-asma-gina-2025",
  name: "Classificação do Controle da Asma (GINA, 2026; ≥6 anos)",
  category: "respiratory-oxygenation",
  description: "Classifica o controle sintomático da asma em pessoas com 6 anos ou mais",
  version: "1.2.0",
  references: [
    "Global Initiative for Asthma. Global Strategy for Asthma Management and Prevention, 2026. Box 2-2.",
    "Brasil. Ministério da Saúde. PCDT da Asma. Portaria Conjunta SAES/SCTIE nº 43, de 24 de março de 2026.",
  ],
  tags: ["asma", "gina", "gina 2026", "controle da asma", "controle sintomático", "whitebook"],
};
