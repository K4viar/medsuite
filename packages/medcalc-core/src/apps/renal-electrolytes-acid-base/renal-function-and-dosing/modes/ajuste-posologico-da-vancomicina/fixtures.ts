import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { VancomycinAdjustmentInput, VancomycinAdjustmentResult } from "./schema";

export const fixtures: Array<
  ClinicalFixture<VancomycinAdjustmentInput, VancomycinAdjustmentResult>
> = [
  {
    id: "vancomycin-high-auc",
    label: "AUC acima do alvo",
    description: "Dose diária proporcionalmente reduzida para alvo AUC 500.",
    input: {
      ageYears: 60,
      currentDailyDoseMg: 2_000,
      currentAuc24: 800,
      targetAuc24: 500,
      infectionScope: "serious-mrsa",
      acceptsMicOneMgLAssumption: true,
      hasReliableCurrentAuc: true,
      hasStablePharmacokinetics: true,
      isPregnant: false,
      isReceivingKidneyReplacementTherapy: false,
    },
    expected: {
      title: "Projeção proporcional de vancomicina por AUC",
      value: 1_250,
      unit: "mg/dia",
      tone: "danger",
      currentExposureBand: "above-target",
      estimatedTargetDailyDoseMg: 1_250,
      lowerDailyDoseForAuc400Mg: 1_000,
      upperDailyDoseForAuc600Mg: 1_500,
      percentChange: -37.5,
      metrics: [
        { label: "AUC atual", value: 800, unit: "mg·h/L" },
        { label: "Faixa de referência", value: "400-600", unit: "mg·h/L" },
        { label: "Mudança estimada", value: "-37.5", unit: "%" },
      ],
      breakdown: [
        { label: "Dose atual", value: 2_000, unit: "mg/dia" },
        { label: "Dose para AUC 400", value: 1_000, unit: "mg/dia" },
        { label: "Dose para AUC 500", value: 1_250, unit: "mg/dia" },
        { label: "Dose para AUC 600", value: 1_500, unit: "mg/dia" },
      ],
      interpretation: {
        severity: "high",
        summary: "AUC atual acima da faixa; projeção proporcional para AUC 500: 1250 mg/dia.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Trate o valor como projeção, não como prescrição: escolha dose, intervalo e duração de infusão com software farmacocinético ou farmácia clínica.",
          "Repita o monitoramento por AUC após a alteração e sempre que função renal, hemodinâmica ou regime mudarem.",
          "A meta internacional 400-600 mg·h/L pressupõe MIC por microdiluição de 1 mg/L e foi validada principalmente em MRSA grave.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O protocolo da SES-MT orienta calcular e revisar o novo regime com ferramenta farmacocinética que considere dose, intervalo, infusão e níveis; esta projeção isolada não substitui esse processo.",
          },
          {
            level: "danger",
            message:
              "Não use em farmacocinética instável, terapia renal substitutiva, gestação ou pediatria. Vale isolado não é implementado.",
          },
        ],
      },
    },
  },
];
