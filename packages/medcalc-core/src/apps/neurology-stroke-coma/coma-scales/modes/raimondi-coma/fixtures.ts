import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { RaimondiComaInput, RaimondiComaResult } from "./schema";

export const fixtures: ClinicalFixture<RaimondiComaInput, RaimondiComaResult>[] = [
  {
    id: "intermediate-response",
    label: "Resposta intermediária",
    input: { ageMonths: 18, closedHeadInjury: true, ocular: 2, verbalRespiration: 2, motor: 3 },
    expected: {
      title: "Escala de Raimondi",
      value: 7,
      unit: "pontos",
      tone: "info",
      score: 7,
      isComplete: true,
      notation: "Raimondi 7: O2 CR2 M3",
      breakdown: [
        { label: "Idade", value: 18, unit: "meses" },
        { label: "População", value: "TCE fechado (população original)" },
        {
          label: "Resposta ocular",
          value: "Pupilas fixas ou motricidade ocular prejudicada",
          points: 2,
        },
        { label: "Choro/respiração", value: "Respiração espontânea", points: 2 },
        { label: "Resposta motora", value: "Retira ao estímulo doloroso", points: 3 },
      ],
      interpretation: {
        severity: "none",
        summary: "Raimondi 7/11; interprete os três componentes no contexto do TCE fechado.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Preserve a notação por componentes; o estudo original correlacionou o escore de admissão com desfecho.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Não foram localizados cutoffs terapêuticos nem recomendação oficial atual para uso preferencial. Não substitui Glasgow pediátrica, exame neurológico ou decisão de via aérea.",
          },
        ],
      },
    },
  },
];
