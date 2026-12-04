import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { MaggicInput, MaggicResult } from "./schema";

export const fixtures: ClinicalFixture<MaggicInput, MaggicResult>[] = [
  {
    id: "high-score-heart-failure",
    label: "IC crônica sintomática com FE reduzida",
    input: {
      ageYears: 75,
      ejectionFractionPercent: 25,
      nyhaClass: 3,
      systolicBpMmHg: 105,
      bmiKgM2: 22,
      creatinineMgDl: 1.8,
      sex: "male",
      isCurrentSmoker: false,
      hasDiabetes: true,
      hasCopd: true,
      hasHeartFailureDurationAtLeast18Months: true,
      isTakingBetaBlocker: false,
      isTakingAceiOrArb: false,
    },
    expected: {
      title: "MAGGIC",
      value: 43,
      unit: "pontos",
      tone: "danger",
      score: 43,
      riskGroup: 6,
      brazilianRiskBand: "high",
      oneYearMortalityPercent: 62.5,
      threeYearMortalityPercent: 90.8,
      metrics: [
        { label: "Faixa do escore", value: "0 a 52 pontos observados" },
        { label: "Estrato brasileiro (2026)", value: "alto (≥29 pontos)" },
        { label: "Grupo original", value: "grupo 6 (≥33 pontos)" },
        { label: "Mortalidade em 1 ano", value: 62.5, unit: "%" },
        { label: "Mortalidade em 3 anos", value: 90.8, unit: "%" },
      ],
      breakdown: [
        { label: "Sexo masculino", value: "sim", points: 1 },
        { label: "Tabagismo atual", value: "não", points: 0 },
        { label: "Diabetes", value: "sim", points: 3 },
        { label: "DPOC", value: "sim", points: 2 },
        { label: "IC ≥18 meses", value: "sim", points: 2 },
        { label: "Sem betabloqueador", value: "sim", points: 3 },
        { label: "Sem IECA/BRA", value: "sim", points: 1 },
        { label: "Fração de ejeção", value: 25, unit: "%", points: 5 },
        { label: "NYHA", value: 3, points: 6 },
        { label: "Creatinina", value: 159.1, unit: "µmol/L", points: 4 },
        { label: "IMC", value: 22, unit: "kg/m²", points: 3 },
        { label: "Pressão sistólica", value: 105, unit: "mmHg", points: 5 },
        { label: "Idade", value: 75, unit: "anos", points: 8 },
      ],
      interpretation: {
        severity: "high",
        summary:
          "MAGGIC 43: risco alto (≥29 pontos) na validação brasileira; grupo 6 (≥33 pontos); mortalidade original em 1 ano 62.5% e em 3 anos 90.8%.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use o resultado apenas como complemento à avaliação prognóstica e à decisão compartilhada em insuficiência cardíaca crônica.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O modelo reflete tratamento da era pré-ARNI, antagonista mineralocorticoide e inibidor de SGLT2; responda IECA/BRA exatamente como no instrumento original e não substitua automaticamente por ARNI.",
          },
          {
            level: "info",
            message:
              "O PCDT brasileiro de 2024 não usa o MAGGIC para definir acesso ou terapia; a tabela original de Pocock et al. não substitui trajetória clínica nem julgamento profissional.",
          },
        ],
      },
    },
  },
];
