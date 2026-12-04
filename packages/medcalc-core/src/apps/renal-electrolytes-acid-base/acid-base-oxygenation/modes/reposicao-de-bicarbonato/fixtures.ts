import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { BicarbonateReplacementInput, BicarbonateReplacementResult } from "./schema";

export const fixtures: ClinicalFixture<
  BicarbonateReplacementInput,
  BicarbonateReplacementResult
>[] = [
  {
    id: "merck-worked-example",
    label: "Exemplo Merck: 70 kg, pH 6,92, PaCO2 40 e HCO3 8",
    input: {
      isAdult: true,
      clinicalContext: "other-severe-acute-acidemia",
      weightKg: 70,
      bloodPh: 6.92,
      paco2MmHg: 40,
      currentBicarbonateMeqL: 8,
    },
    expected: {
      title: "Estimativa teórica pelo método 0,4",
      value: 112,
      unit: "mEq",
      tone: "info",
      bicarbonateDeficitMeq: 112,
      targetBicarbonateMeqL: 12,
      deltaBicarbonateMeqL: 4,
      calculatedBloodPh: 6.92,
      distributionFactor: 0.4,
      clinicalContext: "other-severe-acute-acidemia",
      metrics: [
        { label: "Alvo parcial calculado (pH 7,10)", value: 12, unit: "mEq/L" },
        { label: "Diferença até o alvo", value: 4, unit: "mEq/L" },
        { label: "pH recalculado do par HCO₃⁻/PaCO₂", value: 6.92 },
        { label: "Fator fixo do método", value: 0.4 },
      ],
      interpretation: {
        severity: "none",
        summary:
          "Estimativa matemática pelo método 0,4: 112 mEq. Não corresponde a uma dose prescrita.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Confirme causa, perfusão, ventilação e gasometria seriada antes de qualquer decisão terapêutica.",
          "Se a equipe decidir tratar, siga protocolo local titulado e não administre automaticamente o total estimado.",
        ],
        warnings: [
          {
            level: "danger",
            message:
              "Não converta este resultado diretamente em volume, ampolas, concentração ou velocidade de infusão.",
          },
          {
            level: "caution",
            message:
              "O bicarbonato gera CO₂; ventilação inadequada pode agravar hipercapnia e acidose intracelular ou do sistema nervoso central.",
          },
          {
            level: "caution",
            message:
              "Monitore sódio, potássio, cálcio ionizado, osmolaridade e balanço volêmico; há risco de hipernatremia, hipocalemia, hipocalcemia e sobrecarga.",
          },
          {
            level: "caution",
            message:
              "Na acidemia aguda de outras causas, o benefício depende do contexto. A correção da causa, da perfusão e da ventilação tem precedência.",
          },
        ],
      },
    },
  },
];
