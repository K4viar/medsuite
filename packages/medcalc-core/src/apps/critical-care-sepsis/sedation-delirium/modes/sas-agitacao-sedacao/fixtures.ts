import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { SasInput, SasResult } from "./schema";

export const fixtures: ClinicalFixture<SasInput, SasResult>[] = [
  {
    id: "sas-four",
    label: "SAS 4",
    input: { score: "4" },
    expected: {
      title: "SAS",
      value: 4,
      tone: "neutral",
      score: 4,
      metrics: [{ label: "Agitação/sedação", value: "SAS 4" }],
      interpretation: {
        severity: "none",
        summary: "Calmo, cooperativo, facilmente despertável e segue comandos.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Em pacientes agitados, registre o grau mais grave de agitação observado.",
          "Compare com o alvo individual e avalie dor, delirium, ventilação e segurança antes de ajustar condutas.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A SAS descreve observação atual e não define dose, prognóstico ou alvo universal. Não converta SAS e RASS numericamente.",
          },
          {
            level: "info",
            message:
              "Na COVID-19 sob ventilação mecânica invasiva, a diretriz do Ministério da Saúde recomenda RASS para monitorar a sedação. Use SAS quando for a escala padronizada pelo serviço.",
          },
        ],
      },
    },
  },
];
