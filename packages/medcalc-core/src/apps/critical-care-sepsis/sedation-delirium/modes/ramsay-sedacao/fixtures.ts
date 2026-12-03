import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { RamsayInput, RamsayResult } from "./schema";

export const fixtures: ClinicalFixture<RamsayInput, RamsayResult>[] = [
  {
    id: "ramsay-two",
    label: "Ramsay 2",
    input: { score: "2" },
    expected: {
      title: "Ramsay",
      value: 2,
      tone: "neutral",
      score: 2,
      metrics: [{ label: "Sedação", value: "Ramsay 2" }],
      interpretation: {
        severity: "none",
        summary: "Cooperativo, orientado e tranquilo.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use junto com alvo de sedação, analgesia, ventilação, delirium e protocolo de UTI.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A escala descreve o nível observado; não define dose, prognóstico ou alvo universal. Não converta Ramsay e RASS numericamente.",
          },
          {
            level: "info",
            message:
              "Na COVID-19 sob ventilação mecânica invasiva, a diretriz do Ministério da Saúde recomenda RASS para monitorar a sedação. Use Ramsay quando for a escala padronizada pelo serviço.",
          },
        ],
      },
    },
  },
];
