import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "nihss",
  name: "NIHSS — Escala de AVC do NIH",
  category: "neurology-stroke-coma",
  description: "Escala padronizada para avaliação da gravidade do AVC isquêmico agudo",
  version: "1.1.0",
  references: [
    "NINDS NIH Stroke Scale (março de 2025), itens 1a–11",
    "Ministério da Saúde. Linha de Cuidado do AVC no Adulto (2020), anexo B, figura 4, p. 42",
    "Lyden P, et al. Stroke. 1994;25(11):2220-2226. DOI: 10.1161/01.STR.25.11.2220",
    "Ministério da Saúde. PCDT do AVC Isquêmico Agudo. Portaria Conjunta SAES/SECTICS/MS nº 29/2023",
    "AHA/ASA. 2026 Guideline for the Early Management of Patients With Acute Ischemic Stroke",
  ],
  tags: [
    "avc",
    "neurologia",
    "emergência",
    "avc isquêmico",
    "nihss",
    "escore nihss",
    "escala de avc do nih",
  ],
};
