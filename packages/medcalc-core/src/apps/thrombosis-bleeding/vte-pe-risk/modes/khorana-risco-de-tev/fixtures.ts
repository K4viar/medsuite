import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { KhoranaInput, KhoranaResult } from "./schema";

export const fixtures: ClinicalFixture<KhoranaInput, KhoranaResult>[] = [
  {
    id: "high-risk-cancer-vte",
    label: "Câncer pancreático com marcadores hematológicos",
    input: {
      isAdult: true,
      cancerSite: "very-high-risk",
      platelets10e9L: 420,
      hemoglobinGdl: 9.8,
      usesEsa: false,
      leukocytes10e9L: 12,
      bmi: 36,
    },
    expected: {
      title: "Khorana",
      value: 6,
      unit: "pontos",
      tone: "danger",
      score: 6,
      riskBand: "high",
      metrics: [{ label: "Estrato", value: "alto risco" }],
      breakdown: [
        { label: "Sítio do câncer", value: "Estômago ou pâncreas", points: 2 },
        { label: "Plaquetas ≥350 x10^9/L", value: "420 x10^9/L", points: 1 },
        { label: "Hemoglobina <10 g/dL ou ESA", value: "9.8 g/dL", points: 1 },
        { label: "Leucócitos >11 x10^9/L", value: "12 x10^9/L", points: 1 },
        { label: "IMC ≥35 kg/m²", value: "36 kg/m²", points: 1 },
      ],
      interpretation: {
        severity: "high",
        summary: "Khorana 6: alto risco de TEV associado ao câncer em quimioterapia ambulatorial.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use como apoio à decisão sobre profilaxia farmacológica em pacientes oncológicos ambulatoriais, considerando sangramento, fármacos e diretrizes locais.",
          "A faixa prognóstica original é preservada. Pela ASCO, Khorana ≥2 é limiar para considerar tromboprofilaxia ambulatorial após avaliar risco de sangramento, contraindicações e interações medicamentosas.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O escore foi derivado para pacientes com câncer iniciando quimioterapia; não substitui avaliação individual de trombose e sangramento.",
          },
        ],
      },
    },
  },
];
