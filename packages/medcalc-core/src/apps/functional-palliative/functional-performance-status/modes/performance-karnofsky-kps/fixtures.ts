import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { KpsInput, KpsResult } from "./schema";

export const fixtures: ClinicalFixture<KpsInput, KpsResult>[] = [
  {
    id: "kps-sixty",
    label: "KPS 60",
    input: { score: "60" },
    expected: {
      title: "Karnofsky",
      value: 60,
      unit: "%",
      tone: "warning",
      score: 60,
      metrics: [{ label: "KPS", value: "KPS 60" }],
      interpretation: {
        severity: "moderate",
        summary: "Necessita de assistência ocasional, mas é capaz de cuidar de suas necessidades.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use o KPS como linguagem funcional padronizada, junto com metas de cuidado, doença de base e trajetória clínica.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O escore depende da observação funcional atual e pode mudar com intercorrências reversíveis.",
          },
          {
            level: "caution",
            message:
              "Este módulo usa os descritores da adaptação transcultural KPS-BR (2024), estudada em adultos em oncologia e cuidados paliativos. KPS e ECOG são instrumentos distintos e não intercambiáveis; equivalências publicadas são apenas aproximadas. A versão estudada não estabelece cortes universais para decisões terapêuticas.",
          },
        ],
      },
    },
  },
];
