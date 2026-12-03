import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { FetalBiometryInput, FetalBiometryResult } from "./schema";

export const fixtures: ClinicalFixture<FetalBiometryInput, FetalBiometryResult>[] = [
  {
    id: "fetal-biometry-typical-hadlock",
    label: "Typical second-trimester measures",
    description: "BPD and AC within expected range at 20 weeks and 3 days.",
    input: {
      gaWeeks: 20,
      gaDays: 3,
      measurements: {
        bpd: "48",
        ac_hadlock: "154",
      },
    },
    expected: {
      gaWeeks: 20,
      gaDays: 3,
      totalMeasurements: 2,
      results: [
        {
          id: "bpd",
          label: "Diâmetro Biparietal",
          unit: "mm",
          value: 48,
          mean: 47.76,
          sd: 3,
          sdScale: "measurement",
          zScore: 0.08,
          percentile: 53.2324340095407,
          isExtrapolated: false,
          isOutOfRange: false,
          assessment: { zBand: "within", growthBand: "none", status: "within" },
        },
        {
          id: "ac_hadlock",
          label: "Circunferência Abdominal (Hadlock)",
          unit: "mm",
          value: 154,
          mean: 154.3,
          sd: 13.4,
          sdScale: "measurement",
          zScore: -0.02,
          percentile: 49.25333009863021,
          isExtrapolated: false,
          isOutOfRange: false,
          assessment: { zBand: "within", growthBand: "none", status: "within" },
        },
      ],
      interpretation: {
        severity: "none",
        summary: "2 medida(s) avaliadas em 20 semanas e 3 dias.",
        recommendationLevel: "consider",
        recommendations: [
          "Interpretar percentis e escores Z no contexto do exame ultrassonográfico completo.",
          "Não usar biometria tardia para redatar uma gestação cuja DPP já foi estabelecida; crescimento exige comparação longitudinal entre exames.",
        ],
        warnings: [],
      },
    },
  },
];
