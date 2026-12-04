import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { FriedewaldInput, FriedewaldResult } from "./schema";

export const fixtures: ClinicalFixture<FriedewaldInput, FriedewaldResult>[] = [
  {
    id: "standard-lipid-panel",
    label: "Perfil lipídico em faixa válida",
    input: { totalCholesterolMgDl: 220, hdlMgDl: 50, triglyceridesMgDl: 150 },
    expected: {
      title: "LDL-C Friedewald",
      value: 140,
      unit: "mg/dL",
      tone: "info",
      ldlMgDl: 140,
      vldlEstimateMgDl: 30,
      nonHdlMgDl: 170,
      validByTriglycerides: true,
      metrics: [
        { label: "VLDL estimado", value: 30, unit: "mg/dL" },
        { label: "Colesterol não-HDL", value: 170, unit: "mg/dL" },
        { label: "TG <400 mg/dL", value: "sim" },
      ],
      interpretation: {
        severity: "none",
        summary: "LDL-C calculado por Friedewald: 140 mg/dL.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Não interprete este número como meta isolada; prefira o método recomendado pelo protocolo e estratifique o risco global.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A equação original foi derivada de plasma em jejum e perde acurácia com triglicerídeos elevados ou LDL-C baixo. A SBC 2025 recomenda Martin/Hopkins para todos os indivíduos; a ACC/AHA 2026 também prefere equações mais modernas quando disponíveis.",
          },
        ],
      },
    },
  },
  {
    id: "high-triglycerides-not-calculable",
    label: "Triglicerídeos no limite que invalida Friedewald",
    input: { totalCholesterolMgDl: 260, hdlMgDl: 40, triglyceridesMgDl: 400 },
    expected: {
      title: "LDL-C Friedewald",
      value: "Não calculável",
      tone: "warning",
      ldlMgDl: null,
      vldlEstimateMgDl: null,
      nonHdlMgDl: 220,
      validByTriglycerides: false,
      metrics: [
        { label: "Colesterol não-HDL", value: 220, unit: "mg/dL" },
        { label: "TG <400 mg/dL", value: "não" },
      ],
      interpretation: {
        severity: "none",
        summary: "LDL-C não calculável por Friedewald com triglicerídeos ≥400 mg/dL.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use Martin/Hopkins, colesterol não-HDL ou mensuração de LDL-C conforme o protocolo; o colesterol não-HDL permanece disponível neste resultado.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Triglicerídeos ≥400 mg/dL impedem o uso clínico da fórmula de Friedewald; use Martin/Hopkins, colesterol não-HDL ou mensuração de LDL-C conforme o protocolo aplicável.",
          },
          {
            level: "info",
            message:
              "A equação original foi derivada de plasma em jejum e perde acurácia com triglicerídeos elevados ou LDL-C baixo. A SBC 2025 recomenda Martin/Hopkins para todos os indivíduos; a ACC/AHA 2026 também prefere equações mais modernas quando disponíveis.",
          },
        ],
      },
    },
  },
];
