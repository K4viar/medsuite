import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { LeeVascInput, LeeVascResult } from "./schema";

export const veryHighVascularRiskInput: LeeVascInput = {
  ageYears: 76,
  hasCoronaryArteryDisease: true,
  hasCongestiveHeartFailure: true,
  hasCopd: false,
  hasCreatinineGreaterThan1Point8MgDl: false,
  hasEverSmoked: true,
  hasInsulinDependentDiabetes: false,
  hasLongTermBetaBlockerTherapy: true,
  hasPriorCabgOrPci: true,
};

export const fixtures: ClinicalFixture<LeeVascInput, LeeVascResult>[] = [
  {
    id: "high-lee-vasc",
    label: "Cirurgia vascular com múltiplos preditores",
    input: veryHighVascularRiskInput,
    expected: {
      title: "Lee-Vasc VSG-CRI",
      value: 8,
      unit: "pontos",
      tone: "danger",
      score: 8,
      riskBand: "high",
      cardiacComplicationRiskPercent: 14.3,
      metrics: [{ label: "Evento cardíaco adverso intra-hospitalar", value: 14.3, unit: "%" }],
      breakdown: [
        { label: "Idade", value: 76, unit: "anos", points: 3 },
        { label: "Doença arterial coronariana", value: "sim", points: 2 },
        { label: "Insuficiência cardíaca", value: "sim", points: 2 },
        { label: "DPOC", value: "não", points: 0 },
        { label: "Creatinina >1,8 mg/dL", value: "não", points: 0 },
        { label: "Tabagismo atual ou prévio", value: "sim", points: 1 },
        { label: "Diabetes com insulina", value: "não", points: 0 },
        { label: "Betabloqueador crônico", value: "sim", points: 1 },
        { label: "CABG/PCI prévios", value: "sim", points: -1 },
      ],
      interpretation: {
        severity: "high",
        summary:
          "Lee-Vasc/VSG-CRI 8: risco alto de evento cardíaco adverso intra-hospitalar (~14.3%).",
        recommendationLevel: "recommend",
        recommendations: [
          "Use para cirurgia vascular e integre com o procedimento planejado, urgência, capacidade funcional e avaliação perioperatória atual.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O VSG-CRI foi derivado em cirurgia vascular arterial não emergencial (CEA, bypass de membro inferior, EVAR e reparo aberto de AAA infrarrenal); o endpoint foi IAM, arritmia ou insuficiência cardíaca durante a internação.",
          },
          {
            level: "info",
            message:
              "A Diretriz SBC 2024 agrupa VSG-CRI 0–4 como baixo, 5–6 como intermediário e ≥7 como alto; os percentuais exibidos seguem a tabela granular original do VSG-CRI.",
          },
          {
            level: "info",
            message:
              "Teste de estresse cardíaco anormal aparece entre os preditores da derivação, mas não recebe pontos na tabela de pontos inteiros do VSG-CRI; avalie-o separadamente conforme a diretriz perioperatória atual.",
          },
        ],
      },
    },
  },
];
