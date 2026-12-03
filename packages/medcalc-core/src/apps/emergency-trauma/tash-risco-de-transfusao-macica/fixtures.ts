import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { TashInput, TashResult } from "./schema";

export const fixtures: ClinicalFixture<TashInput, TashResult>[] = [
  {
    id: "severe-hemorrhage-risk",
    label: "Trauma com choque, anemia e FAST positivo",
    input: {
      sex: "male",
      systolicBpMmHg: 90,
      hemoglobinGdl: 8.5,
      hasPositiveFast: true,
      fractureSeverity: "unstablePelvic",
      heartRateBpm: 130,
      baseExcessMmolL: -8,
    },
    expected: {
      title: "TASH",
      value: 25,
      unit: "pontos",
      tone: "danger",
      score: 25,
      massiveTransfusionProbabilityPercent: 93.1,
      metrics: [
        {
          label: "Probabilidade estimada de transfusão maciça (definição original)",
          value: 93.1,
          unit: "%",
        },
        { label: "Faixa do escore", value: "0 a 28 pontos" },
      ],
      breakdown: [
        { label: "Sexo masculino", value: "sim", points: 1 },
        { label: "Pressão sistólica", value: 90, unit: "mmHg", points: 4 },
        { label: "Hemoglobina", value: 8.5, unit: "g/dL", points: 6 },
        { label: "FAST positivo", value: "sim", points: 3 },
        { label: "Critério de fratura", value: "Fratura pélvica clinicamente instável", points: 6 },
        { label: "Frequência cardíaca", value: 130, unit: "bpm", points: 2 },
        { label: "Base excess", value: -8, unit: "mmol/L", points: 3 },
      ],
      interpretation: {
        severity: "high",
        summary: "TASH 25/28; probabilidade estimada de transfusão maciça 93.1%.",
        recommendationLevel: "urgent",
        recommendations: [
          "O aplicativo destaca escores a partir de 16. A equação estima 47,5% aos 16 e 55,0% aos 17 pontos. Em hemorragia grave ou choque, a decisão sobre o protocolo institucional depende da avaliação clínica imediata.",
        ],
        warnings: [
          {
            level: "danger",
            message:
              "Não aguarde o cálculo para controlar o sangramento ou ativar a transfusão maciça quando clinicamente indicada. O TASH não determina transfusão sozinho; instabilidade clínica, sangramento ativo e recursos locais devem prevalecer.",
          },
          {
            level: "info",
            message:
              "Esta interface mantém o modelo original (corte de referência ≥16). O consenso internacional HEMOMAS-II 2023 sugere corte 15 para identificação precoce, enquanto o consenso brasileiro ABHH 2024 lista o TASH entre ferramentas sem definir um corte nacional; não misture essas versões.",
          },
        ],
      },
    },
  },
];
