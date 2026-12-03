import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { PasiInput, PasiResult } from "./schema";

export const fixtures: ClinicalFixture<PasiInput, PasiResult>[] = [
  {
    id: "severe-pasi-example",
    label: "Psoríase em placas com PASI grave",
    input: {
      head: { erythema: 2, induration: 1, scaling: 1, area: 2 },
      upperLimbs: { erythema: 2, induration: 2, scaling: 1, area: 2 },
      trunk: { erythema: 2, induration: 1, scaling: 2, area: 3 },
      lowerLimbs: { erythema: 3, induration: 2, scaling: 2, area: 3 },
    },
    expected: {
      title: "PASI",
      value: 15.7,
      unit: "pontos",
      tone: "danger",
      score: 15.7,
      severityBand: "severe",
      interpretation: {
        severity: "high",
        summary: "PASI 15.7: psoríase grave por faixas práticas.",
        recommendationLevel: "consider",
        recommendations: [
          "Use para seguimento padronizado de psoríase em placas junto com BSA, DLQI, sítios especiais e resposta ao tratamento.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "PASI é uma medida descritiva de psoríase em placas; não é diagnóstico e não deve determinar sozinho elegibilidade ou escolha de tratamento. Considere BSA, DLQI, PGA, sítios especiais, sintomas e comorbidades.",
          },
          {
            level: "info",
            message:
              "Faixas descritivas exibidas (<5 ausente a leve; 5–10 moderada; >10 grave) variam entre estudos e diretrizes. O PCDT brasileiro usa PASI ≤10 versus >10 como um critério de gravidade/tratamento, junto de BSA, DLQI e sítios especiais; não trate essas faixas como equivalentes.",
          },
          {
            level: "info",
            message:
              "O PCDT brasileiro apresenta uma tabela com tronco 0,2 e membros superiores 0,3; esta implementação segue a fórmula original/EMA (tronco 0,3 e membros superiores 0,2). Não combine os dois conjuntos de pesos.",
          },
        ],
      },
    },
  },
];
