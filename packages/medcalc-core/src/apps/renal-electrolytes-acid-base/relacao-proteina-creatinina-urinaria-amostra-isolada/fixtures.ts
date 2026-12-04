import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { UrineProteinCreatinineInput, UrineProteinCreatinineResult } from "./schema";

export const fixtures: ClinicalFixture<
  UrineProteinCreatinineInput,
  UrineProteinCreatinineResult
>[] = [
  {
    id: "spot-sample",
    label: "Amostra isolada com 45/60 mg/dL",
    input: { isAdult: true, isPregnant: false, urineProteinMgDl: 45, urineCreatinineMgDl: 60 },
    expected: {
      title: "Relação proteína/creatinina",
      value: 750,
      unit: "mg/g",
      tone: "warning",
      ratioMgMg: 0.75,
      ratioMgG: 750,
      metrics: [{ label: "Relação proteína/creatinina", value: 0.75, unit: "mg/mg" }],
      interpretation: {
        severity: "low",
        summary: "Relação proteína/creatinina 750 mg/g: proteinúria moderada.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Repita achados positivos, preferencialmente em primeira urina da manhã, e interprete com sedimento urinário, função renal e contexto clínico.",
          "Para rastrear e estratificar DRC em adultos, priorize a relação albumina/creatinina (RAC); a RPC mede proteína total e não substitui a RAC.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Use proteína e creatinina urinárias da mesma amostra isolada e nas mesmas bases de concentração.",
          },
          {
            level: "info",
            message:
              "Variações na excreção de creatinina podem superestimar ou subestimar a RPC. Se o resultado for discordante ou mudar conduta, confirme em amostra temporizada supervisionada.",
          },
          {
            level: "info",
            message:
              "A correlação original com a proteinúria de 24 horas foi validada em função renal estável; interprete com cautela quando a função renal estiver mudando rapidamente.",
          },
        ],
      },
    },
  },
];
