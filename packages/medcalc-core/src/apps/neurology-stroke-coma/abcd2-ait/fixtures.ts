import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { Abcd2Input, Abcd2Result } from "./schema";

export const fixtures: ClinicalFixture<Abcd2Input, Abcd2Result>[] = [
  {
    id: "high-risk-tia",
    label: "AIT de alto risco",
    input: {
      ageYears: 72,
      systolicBp: 165,
      diastolicBp: 92,
      clinicalFeature: "unilateral-weakness",
      durationMinutes: 75,
      diabetes: true,
    },
    expected: {
      title: "ABCD2",
      value: 7,
      unit: "pontos",
      tone: "danger",
      score: 7,
      riskBand: "high",
      twoDayStrokeRiskPercent: 8.1,
      metrics: [
        { label: "Faixa", value: "alto risco histórico" },
        { label: "Estimativa histórica de AVC em 2 dias", value: 8.1, unit: "%" },
      ],
      breakdown: [
        { label: "Idade ≥60 anos", value: "sim", points: 1 },
        { label: "PA inicial ≥140/90 mmHg", value: "sim", points: 1 },
        { label: "Clínica", value: "Fraqueza unilateral", points: 2 },
        { label: "Duração dos sintomas", value: "75 min", points: 2 },
        { label: "Diabetes", value: "sim", points: 1 },
      ],
      interpretation: {
        severity: "high",
        summary:
          "ABCD2 7: alto risco histórico de AVC precoce após AIT; a faixa não define a urgência isoladamente.",
        recommendationLevel: "urgent",
        recommendations: [
          "Encaminhe todo AIT suspeito para avaliação urgente, investigação vascular/cerebral e prevenção secundária; não atrase por ABCD2 baixo.",
        ],
        warnings: [
          {
            level: "danger",
            message:
              "ABCD2 não é teste diagnóstico nem regra segura de alta; não exclui estenose carotídea, fibrilação atrial, AIT recorrente ou lesão em imagem.",
          },
          {
            level: "info",
            message:
              "A linha de cuidado brasileira ainda apresenta o ABCD2 como apoio; a NICE recomenda não usar escores para determinar urgência e avaliar todo AIT suspeito em até 24 horas.",
          },
        ],
      },
    },
  },
];
