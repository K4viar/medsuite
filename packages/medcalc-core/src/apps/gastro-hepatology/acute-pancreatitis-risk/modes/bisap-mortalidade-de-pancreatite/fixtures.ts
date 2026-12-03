import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { BisapInput, BisapResult } from "./schema";

export const fixtures: ClinicalFixture<BisapInput, BisapResult>[] = [
  {
    id: "high-risk-pancreatitis",
    label: "Pancreatite com BISAP 4",
    description:
      "Caso adulto com quatro componentes e mortalidade bruta da coorte de validação original.",
    input: {
      bunMgDl: 34,
      alteredMentalStatus: true,
      sirsCriteriaCount: 2,
      ageYears: 72,
      pleuralEffusion: false,
    },
    expected: {
      title: "BISAP",
      value: 4,
      unit: "pontos",
      tone: "danger",
      score: 4,
      isHighRisk: true,
      validationCohortMortalityPercent: 12.7,
      metrics: [
        { label: "Estrato", value: "maior risco (BISAP >=3)" },
        { label: "Mortalidade hospitalar na validação original", value: "12,7%" },
      ],
      breakdown: [
        { label: "BUN >25 mg/dL", value: "34 mg/dL", points: 1 },
        { label: "Desorientação ou alteração mental mais grave", value: "sim", points: 1 },
        { label: "SIRS >=2 critérios", value: "2 de 4 critérios", points: 1 },
        { label: "Idade >60 anos", value: "72 anos", points: 1 },
        { label: "Derrame pleural", value: "não", points: 0 },
      ],
      interpretation: {
        severity: "high",
        summary: "BISAP 4: grupo de maior risco pelo limiar validado (>=3).",
        recommendationLevel: "recommend",
        recommendations: [
          "BISAP >=3: a diretriz iLATAM-AP 2026 recomenda unidade de cuidados intermediários ou monitorizada; se indisponível, mantenha vigilância estreita.",
          "Classifique a gravidade pela Atlanta Revisada, avalie falência orgânica e reavalie SIRS; a necessidade de UTI depende da resposta ao suporte e da persistência da falência orgânica.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Calcule o BISAP com os piores valores e achados das primeiras 24 horas; o escore não substitui reavaliação seriada.",
          },
          {
            level: "caution",
            message:
              "A mortalidade exibida é a proporção bruta da coorte de validação original e não uma probabilidade individual contemporânea.",
          },
          {
            level: "caution",
            message:
              "A acurácia preditiva do BISAP é limitada; falência orgânica persistente por mais de 48 horas define pancreatite grave na Atlanta Revisada.",
          },
          {
            level: "caution",
            message:
              "Implementação restrita a adultos; BISAP e Ranson não estão prontamente validados para pancreatite aguda pediátrica.",
          },
        ],
      },
    },
  },
];
