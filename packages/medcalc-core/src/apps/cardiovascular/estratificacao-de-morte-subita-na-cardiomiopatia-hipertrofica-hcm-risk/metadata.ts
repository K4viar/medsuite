import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "estratificacao-de-morte-subita-na-cardiomiopatia-hipertrofica-hcm-risk",
  name: "Estratificação de Morte Súbita na Cardiomiopatia Hipertrófica",
  category: "cardiovascular",
  description:
    "Estima risco de morte súbita em 5 anos pelo HCM Risk-SCD, contextualizado pelas diretrizes atuais",
  version: "1.1.0",
  references: [
    "O’Mahony C, et al. Eur Heart J. 2014;35:2010-2020. DOI: 10.1093/eurheartj/eht439",
    "Diretriz sobre Diagnóstico e Tratamento da Cardiomiopatia Hipertrófica – 2024. DOI: 10.36660/abc.20240415",
    "2023 ESC Guidelines for the management of cardiomyopathies. DOI: 10.1093/eurheartj/ehad194",
    "2024 AHA/ACC Multisociety Guideline for HCM. DOI: 10.1161/CIR.0000000000001250",
  ],
  tags: [
    "hcm risk-scd",
    "cardiomiopatia hipertrófica",
    "morte súbita",
    "risco de morte súbita",
    "cmh",
    "cdi",
    "whitebook",
  ],
};
