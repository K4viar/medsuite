import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { Das28CrpInput, Das28CrpResult } from "./schema";

export const fixtures: ClinicalFixture<Das28CrpInput, Das28CrpResult>[] = [
  {
    id: "high-das28-crp",
    label: "Alta atividade por PCR",
    input: { tenderJointCount28: 5, swollenJointCount28: 3, crpMgL: 10, patientGlobalMm: 40 },
    expected: {
      title: "DAS28-CRP",
      value: 4.12,
      unit: "pontos",
      tone: "danger",
      score: 4.12,
      activityBand: "high",
      metrics: [
        { label: "Atividade", value: "alta atividade" },
        { label: "PCR", value: 10, unit: "mg/L" },
      ],
      breakdown: [
        { label: "Articulações dolorosas", value: 5, points: 1.25 },
        { label: "Articulações edemaciadas", value: 3, points: 0.48 },
        { label: "PCR", value: "10 mg/L", points: 1.82 },
        { label: "Avaliação global", value: "40 mm", points: 0.56 },
      ],
      interpretation: {
        severity: "high",
        summary: "DAS28-CRP 4.12: alta atividade da artrite reumatoide.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use junto com avaliação clínica, duração dos sintomas, tratamento atual e metas treat-to-target de artrite reumatoide.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "PCR deve ser informada em mg/L; se o laboratório reportar mg/dL, converta para mg/L antes de usar este módulo.",
          },
          {
            level: "info",
            message:
              "Os cortes do DAS28-PCR (2,3; 2,7; 4,1) são calibrados por Inoue et al. em uma coorte japonesa e não devem ser misturados aos cortes do DAS28-VHS. O PCDT brasileiro 2026 apresenta a tabela tradicional do DAS-28/VHS (remissão ≤2,6) como contexto; não compare diretamente os métodos. O DAS28 também não cobre pés/tornozelos nem atividade extra-articular.",
          },
        ],
      },
    },
  },
];
