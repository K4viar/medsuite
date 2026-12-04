import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "apgar-score",
  name: "Escore de Apgar",
  category: "neonatal-pediatrics",
  description: "Avaliação clínica descritiva do recém-nascido",
  version: "1.1.0",
  references: [
    "Apgar V. Curr Res Anesth Analg. 1953;32(4):260-267.",
    "AAP/ACOG Committee Opinion No. 644: The Apgar Score (2015; reaffirmed 2025).",
    "Sociedade Brasileira de Pediatria. Diretrizes de Reanimação Neonatal 2022 (ciclo 2022–2026).",
    "Ministério da Saúde. Atenção à saúde do recém-nascido: guia para os profissionais de saúde, Vol. I.",
  ],
  tags: ["pediatria", "neonatologia", "apgar", "escore da apgar", "recém-nascido"],
};
