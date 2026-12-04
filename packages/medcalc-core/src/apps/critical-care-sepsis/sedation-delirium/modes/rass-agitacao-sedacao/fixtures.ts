import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { RassInput, RassResult } from "./schema";

export const fixtures: ClinicalFixture<RassInput, RassResult>[] = [
  {
    id: "rass-zero",
    label: "RASS 0",
    input: { score: "0" },
    expected: {
      title: "RASS",
      value: 0,
      tone: "neutral",
      score: 0,
      metrics: [{ label: "Agitação/sedação", value: "RASS 0" }],
      interpretation: {
        severity: "none",
        summary: "Atento e calmo.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Documente um alvo individual de sedação e compare-o com o RASS atual; avalie primeiro dor, delirium, ventilação e segurança.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Na COVID-19 sob ventilação mecânica invasiva, a diretriz brasileira prefere sedação superficial (RASS 0 a -2). Sedação profunda pode ser necessária para assegurar ventilação protetora. Siga a meta individual prescrita.",
          },
          {
            level: "caution",
            message:
              "RASS descreve responsividade atual, não dose ou prognóstico. Bloqueio neuromuscular impede avaliar a resposta motora de forma confiável.",
          },
        ],
      },
    },
  },
];
