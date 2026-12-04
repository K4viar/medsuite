import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { LeeInput, LeeResult } from "./schema";

export const leeBaseInput: LeeInput = {
  hasHighRiskSurgery: false,
  hasIschemicHeartDisease: false,
  hasCongestiveHeartFailure: false,
  hasCerebrovascularDisease: false,
  hasInsulinTherapyForDiabetes: false,
  hasCreatinineGreaterThan2MgDl: false,
};

export const fixtures: ClinicalFixture<LeeInput, LeeResult>[] = [
  {
    id: "class-iii-rcri",
    label: "RCRI classe III",
    input: { ...leeBaseInput, hasHighRiskSurgery: true, hasIschemicHeartDisease: true },
    expected: {
      title: "Lee RCRI",
      value: 2,
      unit: "pontos",
      tone: "warning",
      score: 2,
      riskClass: "III",
      majorCardiacComplicationRiskPercent: 6.6,
      metrics: [
        { label: "Complicação cardíaca maior (validação original)", value: 6.6, unit: "%" },
      ],
      breakdown: [
        { label: "Cirurgia de alto risco", value: "sim", points: 1 },
        { label: "Doença cardíaca isquêmica", value: "sim", points: 1 },
        { label: "Insuficiência cardíaca", value: "não", points: 0 },
        { label: "Doença cerebrovascular", value: "não", points: 0 },
        { label: "Diabetes em uso de insulina", value: "não", points: 0 },
        { label: "Creatinina >2,0 mg/dL", value: "não", points: 0 },
      ],
      interpretation: {
        severity: "moderate",
        summary: "RCRI de Lee classe III; complicação cardíaca maior ~6.6% na validação original.",
        recommendationLevel: "consider",
        recommendations: [
          "Integre com urgência cirúrgica, capacidade funcional, risco do procedimento, condições cardíacas ativas e diretrizes perioperatórias atuais.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O RCRI original foi derivado em adultos ≥50 anos submetidos a cirurgia não cardíaca maior, eletiva e não urgente; não substitui avaliação perioperatória individualizada.",
          },
          {
            level: "info",
            message:
              "O desfecho original incluiu IAM, edema pulmonar, fibrilação ventricular/parada cardíaca primária e bloqueio atrioventricular completo. Mortes cardíacas durante a internação foram relatadas separadamente. A porcentagem exibida vem da validação de 1999. Estimativas de MACE em 30 dias usam outro desfecho.",
          },
          {
            level: "info",
            message:
              "A SBC 2024 usa as classes I–II como baixo, III como intermediário e IV como alto sem fixar valores absolutos; ESC 2022 apresenta estimativas atualizadas de 4/6/10/15% para outro endpoint. Não combine essas tabelas.",
          },
        ],
      },
    },
  },
];
