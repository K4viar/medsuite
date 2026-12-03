import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { EcogInput, EcogResult } from "./schema";

export const fixtures: ClinicalFixture<EcogInput, EcogResult>[] = [
  {
    id: "ecog-two",
    label: "ECOG 2",
    input: { score: "2" },
    expected: {
      title: "ECOG",
      value: 2,
      tone: "warning",
      score: 2,
      metrics: [{ label: "Performance status", value: "ECOG 2" }],
      interpretation: {
        severity: "moderate",
        summary:
          "Ambulatorial e capaz de todo autocuidado, mas incapaz de qualquer atividade laboral; fora do leito mais da metade do período de vigília.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use performance status para comunicar funcionalidade e apoiar elegibilidade terapêutica junto ao contexto clínico.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A classificação deve refletir o estado atual e pode variar conforme observador e intercorrências agudas.",
          },
          {
            level: "caution",
            message:
              "O ECOG-PS foi desenvolvido para performance status em oncologia. ECOG e Karnofsky são instrumentos distintos e não intercambiáveis; equivalências publicadas são apenas aproximadas. Não use o escore isoladamente para definir elegibilidade terapêutica ou prognóstico.",
          },
        ],
      },
    },
  },
];
