import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { UceisInput, UceisResult } from "./schema";

export const fixtures: ClinicalFixture<UceisInput, UceisResult>[] = [
  {
    id: "severe-uceis",
    label: "UCEIS máximo",
    input: {
      vascularPattern: "obliterated",
      bleeding: "luminal-moderate-severe",
      erosionsUlcers: "deep-ulcer",
    },
    expected: {
      title: "UCEIS",
      value: 8,
      unit: "pontos",
      tone: "info",
      score: 8,
      breakdown: [
        { label: "Padrão vascular", value: "obliterated", points: 2 },
        { label: "Sangramento", value: "luminal-moderate-severe", points: 3 },
        { label: "Erosões/úlceras", value: "deep-ulcer", points: 3 },
      ],
      interpretation: {
        severity: "none",
        summary:
          "UCEIS 8/8: escore endoscópico bruto; valores maiores representam achados mais intensos.",
        recommendationLevel: "consider",
        recommendations: [
          "Integre o escore com sintomas, biomarcadores, extensão da doença, histologia e plano terapêutico.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Não há cutoff validado de remissão nem faixas validadas de atividade leve, moderada ou grave para o UCEIS; não defina conduta pelo total isolado.",
          },
          {
            level: "info",
            message:
              "Pontue os três descritores na mesma área mais gravemente afetada; o UCEIS não representa a extensão da doença.",
          },
        ],
      },
    },
  },
];
