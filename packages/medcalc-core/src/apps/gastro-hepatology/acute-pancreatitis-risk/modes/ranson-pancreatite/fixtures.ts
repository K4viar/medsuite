import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { RansonInput, RansonResult } from "./schema";

export const severeRansonInput: RansonInput = {
  etiology: "non-gallstone",
  ageYears: 60,
  wbcPerMm3: 17_000,
  glucoseMgDl: 210,
  ldhUPerL: 400,
  astUPerL: 250,
  hematocritFallPercentagePoints: 11,
  bunChangeMgDl: 6,
  calciumMgDl: 8,
  pao2MmHg: 60,
  baseDeficitMEqL: 4,
  fluidSequestrationLiters: 6,
};

export const fixtures: ClinicalFixture<RansonInput, RansonResult>[] = [
  {
    id: "six-criteria-non-gallstone-pancreatitis",
    label: "Pancreatite não relacionada a cálculos biliares com seis critérios",
    description: "Caso completo de 48 horas com valores exatamente nos limiares não pontuando.",
    input: severeRansonInput,
    expected: {
      title: "Ranson",
      value: 6,
      unit: "pontos",
      tone: "danger",
      score: 6,
      riskBand: "high",
      historicalMortalityEstimate: "~40%",
      metrics: [
        { label: "Critérios positivos", value: 6, unit: "/11" },
        { label: "Mortalidade na série histórica", value: "~40%" },
        { label: "Escopo", value: "adulto, pancreatite não relacionada a cálculos biliares" },
      ],
      breakdown: [
        { label: "Admissão: idade >55 anos", value: "60 anos", points: 1 },
        { label: "Admissão: leucócitos >16.000/mm3", value: "17000/mm3", points: 1 },
        { label: "Admissão: glicose >200 mg/dL", value: "210 mg/dL", points: 1 },
        { label: "Admissão: LDH >350 U/L", value: "400 U/L", points: 1 },
        { label: "Admissão: AST >250 U/L", value: "250 U/L", points: 0 },
        {
          label: "Primeiras 48 h: queda do hematócrito >10 pontos percentuais",
          value: "11 pontos percentuais",
          points: 1,
        },
        {
          label: "Primeiras 48 h: aumento do BUN >5 mg/dL após hidratação",
          value: "6 mg/dL",
          points: 1,
        },
        { label: "Primeiras 48 h: cálcio <8 mg/dL", value: "8 mg/dL", points: 0 },
        { label: "Primeiras 48 h: PaO2 <60 mmHg", value: "60 mmHg", points: 0 },
        { label: "Primeiras 48 h: déficit de base >4 mEq/L", value: "4 mEq/L", points: 0 },
        { label: "Primeiras 48 h: sequestro de fluidos >6 L", value: "6 L", points: 0 },
      ],
      interpretation: {
        severity: "high",
        summary:
          "6 critério(s) de Ranson: faixa histórica 5-6; mortalidade ~40% na série histórica.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Avalie imediatamente falência orgânica e evolução clínica; não aguarde completar 48 horas para escalar suporte quando houver deterioração.",
          "Para predição precoce rotineira, a diretriz iLATAM-AP 2026 recomenda BISAP e SIRS persistente por sua simplicidade, embora a acurácia também seja limitada.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A mortalidade por faixa é histórica, deriva de cuidados da década de 1970 e não representa probabilidade individual contemporânea.",
          },
          {
            level: "caution",
            message:
              "O escore completo exige os dados de admissão e das primeiras 48 horas; dado ausente não pode ser tratado como critério negativo.",
          },
          {
            level: "caution",
            message:
              "Use estes 11 critérios somente em adultos com pancreatite não relacionada a cálculos biliares; a variante biliar tem limiares diferentes.",
          },
          {
            level: "info",
            message:
              "As diretrizes iLATAM-AP (2026) e IAP/APA (2025) ancoram a gravidade atual em falência orgânica e complicações, não no Ranson isolado.",
          },
        ],
      },
    },
  },
];
