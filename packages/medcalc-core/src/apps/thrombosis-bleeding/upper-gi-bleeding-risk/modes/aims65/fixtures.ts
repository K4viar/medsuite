import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { Aims65Input, Aims65Result } from "./schema";

export const fixtures: ClinicalFixture<Aims65Input, Aims65Result>[] = [
  {
    id: "high-risk-ugib",
    label: "Sangramento digestivo alto de maior risco",
    input: { albuminGdl: 2.8, inr: 1.8, alteredMentalStatus: true, systolicBp: 88, ageYears: 72 },
    expected: {
      title: "AIMS65",
      value: 5,
      unit: "pontos",
      tone: "danger",
      score: 5,
      hasElevatedMortalityRisk: true,
      metrics: [{ label: "Leitura prognóstica", value: "mortalidade aumentada (≥2)" }],
      breakdown: [
        { label: "Albumina <3,0 g/dL", value: "2.8 g/dL", points: 1 },
        { label: "INR >1,5", value: 1.8, points: 1 },
        { label: "Estado mental alterado", value: "sim", points: 1 },
        { label: "PAS ≤90 mmHg", value: "88 mmHg", points: 1 },
        { label: "Idade >65 anos", value: "72 anos", points: 1 },
      ],
      interpretation: {
        severity: "high",
        summary:
          "AIMS65 5/5: faixa associada a maior mortalidade em 30 dias na validação de Stanley et al.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use o Glasgow-Blatchford para selecionar pacientes de muito baixo risco e integre ambos à avaliação hemodinâmica e endoscópica.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O AIMS65 foi derivado para mortalidade intra-hospitalar, tempo de internação e custo; não para prever necessidade de intervenção.",
          },
          {
            level: "caution",
            message:
              "Consenso internacional recomenda não usar o AIMS65 para selecionar alta de pacientes de muito baixo risco; para essa finalidade, prefira o Glasgow-Blatchford.",
          },
        ],
      },
    },
  },
];
