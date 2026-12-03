import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "sampson-nih-ldl",
  name: "LDL-C pela equação de Sampson-NIH",
  category: "cardiovascular",
  description: "Estima LDL-C com colesterol total, HDL-C e triglicerídeos em mg/dL.",
  version: "1.0.0",
  references: [
    "Sampson M et al. JAMA Cardiol. 2020;5(5):540–548.",
    "CDC. NHANES 2021–2023, Triglyceride and LDL-Cholesterol.",
    "SBC. Diretriz Brasileira de Dislipidemias e Prevenção da Aterosclerose, 2025.",
  ],
  tags: ["Sampson", "NIH 2", "LDL-C", "lipidograma", "triglicerídeos"],
};
