import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { SimplifiedPesiInput, SimplifiedPesiResult } from "./schema";

export const fixtures: ClinicalFixture<SimplifiedPesiInput, SimplifiedPesiResult>[] = [
  {
    id: "low-risk-spe-si",
    label: "TEP com sPESI baixo risco",
    input: {
      ageYears: 55,
      cancer: false,
      chronicCardiopulmonaryDisease: false,
      heartRate: 88,
      systolicBp: 122,
      oxygenSaturationPercent: 96,
    },
    expected: {
      title: "PESI simplificado",
      value: 0,
      unit: "pontos",
      tone: "info",
      score: 0,
      isLowRisk: true,
      metrics: [{ label: "Estrato", value: "baixo risco (0)" }],
      breakdown: [
        { label: "Idade >80 anos", value: "55 anos", points: 0 },
        { label: "História de câncer", value: "não", points: 0 },
        {
          label: "História de insuficiência cardíaca ou doença pulmonar crônica",
          value: "não",
          points: 0,
        },
        { label: "FC ≥110 bpm", value: "88 bpm", points: 0 },
        { label: "PAS <100 mmHg", value: "122 mmHg", points: 0 },
        { label: "SpO₂ <90%", value: "96%", points: 0 },
      ],
      interpretation: {
        severity: "low",
        summary: "PESI simplificado 0: baixo risco pelo escore.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use com estabilidade hemodinâmica, disfunção ventricular, biomarcadores, risco de sangramento e viabilidade de seguimento.",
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
