import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { HcmRiskScdInput, HcmRiskScdResult } from "./schema";

export const fixtures: ClinicalFixture<HcmRiskScdInput, HcmRiskScdResult>[] = [
  {
    id: "intermediate-risk-hcm",
    label: "CMH com TVNS e risco intermediário",
    input: {
      ageYears: 50,
      maxWallThicknessMm: 20,
      leftAtrialDiameterMm: 45,
      maxLvotGradientMmHg: 30,
      hasFamilyHistoryScd: false,
      hasNsvt: true,
      hasUnexplainedSyncope: false,
      hasPriorCardiacArrestVfOrSustainedVt: false,
      hasLvefBelow50Percent: false,
      hasLvApicalAneurysm: false,
      hasExtensiveLge: false,
    },
    expected: {
      title: "HCM Risk-SCD",
      value: 4.96,
      unit: "%",
      tone: "warning",
      prognosticIndex: 3.237,
      riskPercent: 4.96,
      riskBand: "intermediate",
      metrics: [
        { label: "Categoria ESC", value: "risco intermediário (4% a <6%)" },
        { label: "Índice prognóstico", value: 3.237 },
      ],
      breakdown: [
        { label: "Idade clínica", value: 50, unit: "anos" },
        { label: "Espessura máxima do VE", value: 20, unit: "mm" },
        { label: "Diâmetro do átrio esquerdo", value: 45, unit: "mm" },
        { label: "Gradiente máximo da VSVE", value: 30, unit: "mmHg" },
        { label: "História familiar de MSC", value: "não" },
        { label: "TV não sustentada", value: "sim" },
        { label: "Síncope inexplicada", value: "não" },
        { label: "FEVE <50%", value: "não" },
        { label: "Aneurisma apical do VE", value: "não" },
        { label: "Realce tardio extenso", value: "não" },
      ],
      interpretation: {
        severity: "moderate",
        summary: "Risco de morte súbita em 5 anos: 4.96% (risco intermediário (4% a <6%)).",
        recommendationLevel: "consider",
        recommendations: [
          "Risco ESC 4% a <6%: CDI pode ser considerado individualmente após avaliação detalhada e decisão compartilhada.",
          "A AHA/ACC 2024 permite considerar CDI quando há TVNS sem marcador maior; a SBC 2024 exige o padrão de maior carga para dar peso próprio. Confirme frequência, duração e velocidade antes de aplicar a via vigente.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O HCM Risk-SCD não substitui julgamento especializado e não se aplica a prevenção secundária após parada, FV ou TV sustentada.",
          },
          {
            level: "info",
            message:
              "As vias não são intercambiáveis: a SBC 2024 prioriza fatores de risco e idade, a ESC 2023 começa pelo HCM Risk-SCD e a AHA/ACC 2024 usa uma estratégia por marcadores maiores e modificadores.",
          },
          {
            level: "info",
            message:
              "O coeficiente familiar usa a definição original: morte súbita em familiar de 1º grau com <40 anos ou com CMH confirmada em qualquer idade. A SBC 2024 também considera familiares de 1º ou 2º grau com ≤50 anos e, quando múltiplos, de 3º grau.",
          },
          {
            level: "info",
            message:
              "O modelo usa TVNS como variável binária (≥3 batimentos, ≥120 bpm e <30 s). Na via SBC 2024, o peso próprio para CDI depende de episódios frequentes (≥3), longos (≥10 batimentos) e rápidos (≥200 bpm).",
          },
        ],
      },
    },
  },
];
