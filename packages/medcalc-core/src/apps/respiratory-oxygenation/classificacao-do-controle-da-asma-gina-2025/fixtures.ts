import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { AsthmaControlInput, AsthmaControlResult } from "./schema";

export const fixtures: ClinicalFixture<AsthmaControlInput, AsthmaControlResult>[] = [
  {
    id: "uncontrolled-asthma",
    label: "Três critérios presentes",
    input: {
      ageYears: 12,
      hasDaytimeSymptomsMoreThanTwicePerWeek: true,
      hasAnyNightWakingDueToAsthma: true,
      hasRelieverUseMoreThanTwicePerWeek: false,
      hasAnyActivityLimitation: true,
    },
    expected: {
      title: "Controle da asma (GINA 2026)",
      value: "não controlada",
      tone: "danger",
      score: 3,
      controlLevel: "uncontrolled",
      metrics: [{ label: "Critérios presentes", value: 3, unit: "/4" }],
      breakdown: [
        { label: "Sintomas diurnos >2 vezes/semana", value: "sim", points: 1 },
        { label: "Despertar noturno por asma", value: "sim", points: 1 },
        { label: "SABA de alívio >2 vezes/semana", value: "não", points: 0 },
        { label: "Limitação de atividade", value: "sim", points: 1 },
      ],
      interpretation: {
        severity: "high",
        summary: "GINA 2026: 3 de 4 critérios presentes; asma não controlada.",
        recommendationLevel: "recommend",
        recommendations: [
          "Reavalie adesão, técnica inalatória, exposição a gatilhos e necessidade de ajuste terapêutico conforme estratégia GINA.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Esta é uma classificação de controle sintomático das últimas 4 semanas. Avalie separadamente risco futuro, exacerbações, função pulmonar, comorbidades e o período desde a última revisão.",
          },
          {
            level: "info",
            message:
              "O critério de alívio da GINA 2026 se refere a SABA para sintomas; não inclui reliever ICS-formoterol nem uso preventivo antes de exercício.",
          },
          {
            level: "caution",
            message:
              "Aplicável a pessoas com 6 anos ou mais. Para crianças de até 5 anos, use a avaliação própria do PCDT da Asma 2026; não extrapole estes limiares.",
          },
        ],
      },
    },
  },
];
