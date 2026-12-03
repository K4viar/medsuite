import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { MeanArterialPressureInput, MeanArterialPressureResult } from "./schema";

export const fixtures: ClinicalFixture<MeanArterialPressureInput, MeanArterialPressureResult>[] = [
  {
    id: "normal-bp",
    label: "PA 120/80 mmHg",
    input: { systolicBpMmHg: 120, diastolicBpMmHg: 80 },
    expected: {
      title: "PAM estimada",
      value: 93,
      unit: "mmHg",
      tone: "info",
      mapMmHg: 93,
      mapBeforeDisplayRoundingMmHg: 93.3,
      isBelowContextual65MmHg: false,
      pulsePressureMmHg: 40,
      metrics: [
        { label: "Antes do arredondamento de tela", value: 93.3, unit: "mmHg" },
        { label: "Pressão de pulso", value: 40, unit: "mmHg" },
      ],
      interpretation: {
        severity: "none",
        summary: "PAM estimada: 93 mmHg.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Confirme a técnica de aferição e interprete a pressão junto com perfusão, pressão basal, comorbidades e trajetória clínica.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Esta é uma aproximação para frequência cardíaca e onda de pulso usuais. Ela não substitui a PAM medida pelo monitor oscilométrico nem a média integrada da onda arterial.",
          },
          {
            level: "caution",
            message:
              "No choque séptico, a SSC de 2026 recomenda alvo inicial de 65 mmHg, não um limite universal. A partir dos 65 anos, sugere uma faixa inicial de 60–65 mmHg. A ESICM de 2025 admite alvos maiores em contextos como hipertensão crônica responsiva e trauma cranioencefálico grave.",
          },
        ],
      },
    },
  },
];
