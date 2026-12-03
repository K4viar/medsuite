import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { MdrdInput, MdrdResult } from "./schema";

export const fixtures: ClinicalFixture<MdrdInput, MdrdResult>[] = [
  {
    id: "adult-male-mdrd",
    label: "Homem 60 anos, creatinina 1,2 mg/dL",
    input: {
      ageYears: 60,
      serumCreatinineMgDl: 1.2,
      sex: "male",
      isPregnant: false,
      hasUnstableCreatinine: false,
      isHistoricalReportComparison: true,
    },
    expected: {
      title: "MDRD histórica sem multiplicador 1,212",
      value: 61.8,
      unit: "mL/min/1,73 m²",
      tone: "info",
      egfrMlMin173m2: 61.8,
      metrics: [
        { label: "Equação", value: "MDRD IDMS histórica — ramo sem ×1,212" },
        { label: "Finalidade", value: "Comparação de relatório histórico" },
      ],
      interpretation: {
        severity: "none",
        summary: "Resultado MDRD histórico sem o multiplicador 1,212: 61.8 mL/min/1,73 m².",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Não use este resultado para uma decisão clínica atual; prefira CKD-EPI 2021 sem raça ou a equação definida pelo protocolo vigente.",
          "Use apenas para interpretar ou comparar um relatório histórico que empregou este mesmo ramo da MDRD.",
        ],
        warnings: [
          {
            level: "danger",
            message:
              "Não existe MDRD validada como uma nova equação “sem raça”: este cálculo reproduz somente o ramo histórico original sem o multiplicador 1,212.",
          },
          {
            level: "caution",
            message:
              "O PCDT brasileiro de DRC (2024) recomenda CKD-EPI para avaliação da TFG, e o KDIGO 2024 orienta evitar raça no cálculo da eTFG.",
          },
          {
            level: "info",
            message:
              "A MDRD exige creatinina IDMS em estado estável e perde acurácia em TFG mais alta ou com determinantes não renais da creatinina.",
          },
        ],
      },
    },
  },
];
