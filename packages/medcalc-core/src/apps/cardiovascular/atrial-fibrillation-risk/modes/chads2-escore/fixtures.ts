import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { Chads2Input, Chads2Result } from "./schema";

export const fixtures: ClinicalFixture<Chads2Input, Chads2Result>[] = [
  {
    id: "high-risk-chads2",
    label: "FA com IC, HAS, idade avançada e AVC prévio",
    input: {
      hasCongestiveHeartFailure: true,
      hasHypertension: true,
      ageAtLeast75: true,
      hasDiabetes: false,
      hasPriorStrokeOrTia: true,
    },
    expected: {
      title: "CHADS2",
      value: 5,
      unit: "pontos",
      tone: "danger",
      score: 5,
      annualStrokeRiskPercent: 12.5,
      metrics: [{ label: "Risco anual de AVC sem terapia", value: 12.5, unit: "%" }],
      breakdown: [
        { label: "Insuficiência cardíaca", value: "sim", points: 1 },
        { label: "Hipertensão", value: "sim", points: 1 },
        { label: "Idade >=75 anos", value: "sim", points: 1 },
        { label: "Diabetes", value: "não", points: 0 },
        { label: "AVC ou AIT prévio", value: "sim", points: 2 },
      ],
      interpretation: {
        severity: "high",
        summary: "CHADS2 5/6; risco anual de AVC estimado 12.5% sem terapia antitrombótica.",
        recommendationLevel: "consider",
        recommendations: [
          "Use o CHA₂DS₂-VA e a diretriz vigente para decisões atuais de anticoagulação; mantenha o CHADS2 apenas como comparação histórica.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "CHADS2 é um modelo histórico e não substitui o CHA₂DS₂-VA adotado pela SBC 2025.",
          },
        ],
      },
    },
  },
];
