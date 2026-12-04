import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { Fib4Input, Fib4Result } from "./schema";

export const fixtures: ClinicalFixture<Fib4Input, Fib4Result>[] = [
  {
    id: "sterling-hepatitis-c-high-probability",
    label: "Exemplo original de FIB-4 alto em hepatite C",
    description:
      "Caso numérico publicado por Sterling et al.; a interpretação usa os limites atuais do PCDT brasileiro de hepatite C.",
    input: {
      clinicalContext: "chronic-hepatitis-c",
      ageYears: 45,
      hasAcuteIllness: false,
      astUL: 110,
      altUL: 100,
      platelets10e9L: 99,
    },
    expected: {
      title: "FIB-4",
      value: 5,
      tone: "danger",
      score: 5,
      clinicalContext: "chronic-hepatitis-c",
      riskBand: "high",
      metrics: [
        { label: "Via clínica", value: "Hepatite C crônica — PCDT MS 2026" },
        { label: "Classificação", value: "alta probabilidade de F3-F4 (≥3,25; PCDT MS 2026)" },
      ],
      breakdown: [
        { label: "Idade", value: 45, unit: "anos" },
        { label: "AST", value: 110, unit: "U/L" },
        { label: "ALT", value: 100, unit: "U/L" },
        { label: "Plaquetas", value: 99, unit: "× 10⁹/L" },
        { label: "Doença aguda atual", value: "não" },
      ],
      interpretation: {
        severity: "high",
        summary: "FIB-4 5: alta probabilidade de F3-F4 (≥3,25; PCDT MS 2026).",
        recommendationLevel: "recommend",
        recommendations: [
          "O PCDT indica alta probabilidade de F3-F4; organize avaliação especializada e confirmação do estadiamento.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Via brasileira implementada: o PCDT de hepatite C de 2026 usa <1,45, zona cinzenta de 1,45 a <3,25 e alta probabilidade a partir de 3,25.",
          },
          {
            level: "caution",
            message:
              "O FIB-4 é uma triagem de probabilidade e não determina sozinho o estágio histológico; causas não hepáticas de AST, ALT ou plaquetopenia podem distorcer o resultado.",
          },
        ],
      },
    },
  },
  {
    id: "sbd-diabetes-secondary-assessment",
    label: "Pré-DM/DM2 com indicação de elastografia pela SBD",
    description:
      "FIB-4 1,5 em adulto >65 anos continua exigindo elastografia na via brasileira específica para pré-DM/DM2.",
    input: {
      clinicalContext: "masld-prediabetes-or-type2-diabetes",
      ageYears: 70,
      hasAcuteIllness: false,
      astUL: 30,
      altUL: 25,
      platelets10e9L: 280,
    },
    expected: {
      title: "FIB-4",
      value: 1.5,
      tone: "warning",
      score: 1.5,
      clinicalContext: "masld-prediabetes-or-type2-diabetes",
      riskBand: "indeterminate",
      metrics: [
        { label: "Via clínica", value: "MASLD/DHEM com pré-DM ou DM2 — SBD 2025" },
        {
          label: "Classificação",
          value: "investigação adicional indicada (1,30 a <2,67; via SBD 2025)",
        },
      ],
      breakdown: [
        { label: "Idade", value: 70, unit: "anos" },
        { label: "AST", value: 30, unit: "U/L" },
        { label: "ALT", value: 25, unit: "U/L" },
        { label: "Plaquetas", value: 280, unit: "× 10⁹/L" },
        { label: "Doença aguda atual", value: "não" },
      ],
      interpretation: {
        severity: "moderate",
        summary: "FIB-4 1.5: investigação adicional indicada (1,30 a <2,67; via SBD 2025).",
        recommendationLevel: "recommend",
        recommendations: [
          "Na via SBD 2025, FIB-4 ≥1,3 indica investigação adicional com elastografia transitória.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Via brasileira implementada: a SBD 2025 recomenda FIB-4 para todos os adultos com pré-DM/DM2 e elastografia transitória quando FIB-4 ≥1,3; a diretriz não cria exceção etária em >65 anos.",
          },
          {
            level: "caution",
            message:
              "O FIB-4 é uma triagem de probabilidade, não diagnostica MASH nem determina sozinho o estágio histológico; causas não hepáticas de AST, ALT ou plaquetopenia podem distorcer o resultado.",
          },
        ],
      },
    },
  },
];
