import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { SanFranciscoSyncopeInput, SanFranciscoSyncopeResult } from "./schema";

export const fixtures: ClinicalFixture<SanFranciscoSyncopeInput, SanFranciscoSyncopeResult>[] = [
  {
    id: "high-risk-syncope",
    label: "Síncope com critério CHESS",
    input: {
      alteredMentalStatus: false,
      alcoholOrDrugRelatedLossOfConsciousness: false,
      definiteSeizure: false,
      headTraumaRelatedLossOfConsciousness: false,
      chfHistory: false,
      hematocritPercent: 28,
      abnormalEcg: true,
      shortnessOfBreath: false,
      systolicBp: 105,
    },
    expected: {
      title: "San Francisco Syncope",
      value: 2,
      unit: "critérios",
      tone: "danger",
      score: 2,
      isHighRisk: true,
      outcomeHorizonDays: 7,
      metrics: [
        { label: "Estrato", value: "alto risco" },
        { label: "Horizonte do desfecho", value: "7 dias" },
      ],
      breakdown: [
        { label: "História de insuficiência cardíaca", value: "não", points: 0 },
        { label: "Hematócrito <30%", value: "28%", points: 1 },
        { label: "ECG anormal (ritmo não sinusal ou alteração nova)", value: "sim", points: 1 },
        { label: "Queixa de falta de ar", value: "não", points: 0 },
        { label: "PAS <90 mmHg", value: "105 mmHg", points: 0 },
      ],
      interpretation: {
        severity: "high",
        summary:
          "Ao menos um critério CHESS: maior risco de desfecho grave em até 7 dias após síncope.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use somente após a avaliação clínica inicial (história detalhada, exame físico e ECG de 12 derivações); investigue causas cardíacas, hemorrágicas, neurológicas e tromboembólicas conforme a apresentação.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Validações externas tiveram desempenho variável. A validação prospectiva de 2006 usou desfechos em 30 dias, enquanto este cartão reproduz a janela de 7 dias da derivação original; não use isoladamente para decidir alta da emergência.",
          },
          {
            level: "info",
            message:
              "O protocolo brasileiro de síncope considera dispneia, hipotensão, ECG de risco e cardiopatia motivos para avaliação urgente; CHESS não substitui esses critérios nem o julgamento clínico.",
          },
        ],
      },
    },
  },
];
