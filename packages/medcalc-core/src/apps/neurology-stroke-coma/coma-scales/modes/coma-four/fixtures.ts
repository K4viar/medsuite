import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { FourInput, FourResult } from "./schema";

export const fixtures: ClinicalFixture<FourInput, FourResult>[] = [
  {
    id: "moderate-four",
    label: "FOUR 10",
    input: {
      eye: "opensToVoice",
      motor: "localizes",
      brainstem: "allPresent",
      respiration: "aboveVentilatorRate",
    },
    expected: {
      title: "FOUR",
      value: 10,
      unit: "pontos",
      tone: "info",
      score: 10,
      maxScore: 16,
      isComplete: true,
      notation: "FOUR 10: E2 M3 B4 R1",
      breakdown: [
        { label: "Olhos", value: "Abre os olhos ao chamado alto", points: 2 },
        { label: "Motor", value: "Localiza dor", points: 3 },
        { label: "Tronco encefálico", value: "Reflexos pupilar e corneano presentes", points: 4 },
        {
          label: "Respiração",
          value: "Intubado, respira acima da frequência do ventilador",
          points: 1,
        },
      ],
      interpretation: {
        severity: "none",
        summary: "FOUR 10/16; interprete os quatro componentes e a evolução seriada.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use para comunicação neurológica seriada, integrando causa do coma, sedação, pupilas e ventilação.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Não há faixas universais de gravidade no instrumento original. O total não substitui os quatro domínios, avaliação neurológica ou investigação da etiologia do coma.",
          },
        ],
      },
    },
  },
];
