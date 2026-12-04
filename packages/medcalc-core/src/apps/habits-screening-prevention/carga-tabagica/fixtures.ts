import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { CargaTabagicaInput, CargaTabagicaResult } from "./schema";

export const fixtures: ClinicalFixture<CargaTabagicaInput, CargaTabagicaResult>[] = [
  {
    id: "thirty-pack-years",
    label: "Um maço por dia por 30 anos",
    input: { cigarettesPerDay: 20, yearsSmoked: 30 },
    expected: {
      title: "Carga tabágica",
      value: 30,
      unit: "maços-ano",
      tone: "info",
      packYears: 30,
      metrics: [
        { label: "Maços por dia", value: 1 },
        { label: "Componente ANS de 20 maços-ano", value: "atingido" },
      ],
      breakdown: [
        { label: "Cigarros por dia", value: 20 },
        { label: "Anos fumados", value: 30, unit: "anos" },
      ],
      interpretation: {
        severity: "none",
        summary: "Carga tabágica estimada: 30 maços-ano.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Se o consumo variou ao longo do tempo, calcule cada período separadamente ou informe uma média ponderada pela duração. Registre também tempo desde a cessação, outros produtos de tabaco e sintomas.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Maços-ano quantifica a exposição cumulativa a cigarros (considerando 20 cigarros por maço) e não mede risco individual absoluto nem diagnostica doença.",
          },
          {
            level: "caution",
            message:
              "Na saúde suplementar brasileira, 20 maços-ano é apenas um critério de alto risco da RN ANS 644/2025: a decisão compartilhada sobre TC de baixa dose considera também idade de 50–80 anos, tabagismo atual ou cessação há menos de 15 anos e ausência de sintomas. O INCA não recomenda rastreamento populacional; não use este número isoladamente para indicar exame.",
          },
        ],
      },
    },
  },
];
