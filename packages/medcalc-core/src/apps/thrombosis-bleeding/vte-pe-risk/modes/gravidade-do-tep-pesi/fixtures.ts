import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { PesiInput, PesiResult } from "./schema";

export const fixtures: ClinicalFixture<PesiInput, PesiResult>[] = [
  {
    id: "high-risk-pe",
    label: "TEP com PESI classe V",
    input: {
      ageYears: 82,
      sex: "male",
      cancer: true,
      heartFailure: false,
      chronicLungDisease: true,
      heartRate: 118,
      systolicBp: 92,
      respiratoryRate: 32,
      temperatureC: 35.8,
      alteredMentalStatus: false,
      oxygenSaturationPercent: 88,
    },
    expected: {
      title: "PESI",
      value: 242,
      unit: "pontos",
      tone: "danger",
      score: 242,
      riskClass: "V",
      metrics: [{ label: "Classe", value: "classe V" }],
      breakdown: [
        { label: "Idade", value: "82 anos", points: 82 },
        { label: "Sexo masculino", value: "sim", points: 10 },
        { label: "História de câncer", value: "sim", points: 30 },
        { label: "História de insuficiência cardíaca", value: "não", points: 0 },
        { label: "História de doença pulmonar crônica", value: "sim", points: 10 },
        { label: "FC ≥110 bpm", value: "118 bpm", points: 20 },
        { label: "PAS <100 mmHg", value: "92 mmHg", points: 30 },
        { label: "FR ≥30 irpm", value: "32 irpm", points: 20 },
        { label: "Temperatura <36°C", value: "35.8 °C", points: 20 },
        { label: "Estado mental alterado", value: "não", points: 0 },
        { label: "SpO₂ <90%", value: "88%", points: 20 },
      ],
      interpretation: {
        severity: "critical",
        summary: "PESI 242: classe V de risco em embolia pulmonar.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use com avaliação de estabilidade hemodinâmica, marcadores de disfunção ventricular, troponina, sangramento e contexto social antes de decidir manejo ambulatorial.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A diretriz AHA/ACC 2026 integra PESI/sPESI a estabilidade hemodinâmica e respiratória, disfunção de VD, biomarcadores e contexto social; escore baixo isolado não define manejo ambulatorial.",
          },
        ],
      },
    },
  },
];
