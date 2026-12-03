import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { MayoInput, MayoResult } from "./schema";

export const fixtures: ClinicalFixture<MayoInput, MayoResult>[] = [
  {
    id: "moderate-ulcerative-colitis",
    label: "RCU moderada",
    input: {
      stoolFrequencyScore: 2,
      rectalBleedingScore: 2,
      endoscopyScore: 2,
      physicianGlobalScore: 1,
    },
    expected: {
      title: "Mayo completo",
      value: 7,
      unit: "pontos",
      tone: "warning",
      score: 7,
      activityBand: "moderate",
      metrics: [{ label: "Faixa histórica", value: "atividade moderada" }],
      breakdown: [
        { label: "Frequência evacuatória", value: 2, points: 2 },
        { label: "Sangramento retal", value: 2, points: 2 },
        { label: "Endoscopia", value: 2, points: 2 },
        { label: "Avaliação global médica", value: 1, points: 1 },
      ],
      interpretation: {
        severity: "moderate",
        summary:
          "Mayo completo 7/12: faixa histórica de atividade moderada em retocolite ulcerativa.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Interprete com extensão da doença, biomarcadores, histologia, tratamento atual e objetivo clínico/endoscópico.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O PCDT brasileiro usa critérios clínicos de Truelove-Witts para orientar a gravidade terapêutica; não transforme esta faixa histórica do Mayo em decisão de tratamento isolada.",
          },
          {
            level: "info",
            message:
              "O Mayo completo não foi validado contra uma medida independente; a orientação regulatória contemporânea usa Mayo modificado, sem avaliação global médica e sem friabilidade no subescore endoscópico 1.",
          },
        ],
      },
    },
  },
];
