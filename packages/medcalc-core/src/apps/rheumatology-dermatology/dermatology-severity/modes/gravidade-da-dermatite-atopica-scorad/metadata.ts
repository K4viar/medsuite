import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata = {
  id: "gravidade-da-dermatite-atopica-scorad",
  name: "Gravidade da Dermatite Atópica (SCORAD)",
  category: "rheumatology-dermatology",
  description: "Calcula SCORAD por extensão, intensidade e sintomas subjetivos",
  version: "1.1.1",
  references: [
    "European Task Force on Atopic Dermatitis. Severity scoring of atopic dermatitis: the SCORAD index. Dermatology. 1993;186(1):23-31. DOI:10.1159/000247298.",
    "Kunz B, et al. Clinical validation and guidelines for the SCORAD index. Dermatology. 1997;195(1):10-19. DOI:10.1159/000245677.",
    "Brasil. Ministério da Saúde. Protocolo Clínico e Diretrizes Terapêuticas da Dermatite Atópica. Portaria Conjunta SAES/SECTICS nº 28, de 27 de novembro de 2025. https://www.gov.br/saude/pt-br/assuntos/pcdt/d/dermatite-atopica.",
    "Sociedade Brasileira de Dermatologia. Consenso sobre o manejo terapêutico da dermatite atópica: atualização sobre fototerapia e terapia sistêmica. Anais Brasileiros de Dermatologia. 2023;98(6):814-836. DOI:10.1016/j.abd.2023.04.003.",
  ],
  tags: ["scorad", "dermatite atópica", "eczema", "gravidade dermatite", "whitebook"],
} satisfies CalculatorMetadata;
