import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { Das28EsrInput, Das28EsrResult } from "./schema";

export const fixtures: ClinicalFixture<Das28EsrInput, Das28EsrResult>[] = [
  {
    id: "moderate-das28-esr",
    label: "Atividade moderada por VHS",
    input: { tenderJointCount28: 5, swollenJointCount28: 3, esrMmH: 20, patientGlobalMm: 40 },
    expected: {
      title: "DAS28-VHS",
      value: 4.39,
      unit: "pontos",
      tone: "warning",
      score: 4.39,
      activityBand: "moderate",
      metrics: [
        { label: "Atividade", value: "atividade moderada" },
        { label: "VHS", value: 20, unit: "mm/h" },
      ],
      breakdown: [
        { label: "Articulações dolorosas", value: 5, points: 1.25 },
        { label: "Articulações edemaciadas", value: 3, points: 0.48 },
        { label: "VHS", value: "20 mm/h", points: 2.1 },
        { label: "Avaliação global", value: "40 mm", points: 0.56 },
      ],
      interpretation: {
        severity: "moderate",
        summary: "DAS28-VHS 4.39: atividade moderada da artrite reumatoide.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use junto com avaliação clínica, duração dos sintomas, tratamento atual e metas treat-to-target de artrite reumatoide.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O DAS28 usa 28 articulações e pode subestimar atividade em pés/tornozelos ou doença extra-articular não capturada.",
          },
          {
            level: "info",
            message:
              "Este módulo segue o PCDT brasileiro 2026 para DAS-28/VHS (remissão ≤2,6). Fontes clássicas DAS28/EULAR comumente usam <2,6; não misture essa convenção nem compare diretamente o DAS28-VHS com o DAS28-PCR.",
          },
        ],
      },
    },
  },
];
