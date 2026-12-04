import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "tc-precoce-aspects",
  name: "Escore de TC Precoce (ASPECTS)",
  category: "neurology-stroke-coma",
  description:
    "Calcula o ASPECTS clássico em TC sem contraste do território da ACM; não substitui seleção de reperfusão",
  version: "1.1.0",
  references: [
    "Barber PA, et al. Lancet. 2000;355(9216):1670-1674. DOI: 10.1016/S0140-6736(00)02237-6",
    "Ministério da Saúde (Brasil). PCDT do AVC isquêmico agudo, Portaria Conjunta SAES/SECTICS nº 29/2023 (página atualizada em 2025).",
    "Prabhakaran S, et al. 2026 AHA/ASA Guideline for the Early Management of Patients With Acute Ischemic Stroke. Stroke. 2026. DOI: 10.1161/STR.0000000000000513",
  ],
  tags: ["aspects", "tc precoce", "avc", "acm", "stroke", "whitebook"],
};
