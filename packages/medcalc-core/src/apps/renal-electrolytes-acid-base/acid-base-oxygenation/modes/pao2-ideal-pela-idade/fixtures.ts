import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { IdealPao2Input, IdealPao2Result } from "./schema";

export const fixtures: Array<ClinicalFixture<IdealPao2Input, IdealPao2Result>> = [
  {
    id: "ideal-pao2-70y",
    label: "Adulto 70 anos",
    description: "PaO2 esperada pela regressão etária.",
    input: { ageYears: 70 },
    expected: {
      title: "PaO2 esperada pela idade (Sorbini)",
      value: 78.9,
      unit: "mmHg",
      tone: "info",
      expectedPao2MmHg: 78.9,
      metrics: [
        { label: "Idade", value: 70, unit: "anos" },
        { label: "Fórmula", value: "109 - 0,43 x idade" },
      ],
      breakdown: [{ label: "PaO2 esperada", value: 78.9, unit: "mmHg" }],
      interpretation: {
        severity: "none",
        summary:
          "PaO2 esperada em ar ambiente ao nível do mar, em referência de decúbito supino: 78.9 mmHg.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use apenas como média fisiológica aproximada em adulto saudável, em decúbito, respirando ar ambiente ao nível do mar.",
          "Para hipoxemia, interprete em conjunto com FiO2, PaCO2, gradiente A-a, altitude, hemoglobina, saturação e contexto clínico.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A regressão de 1968 estima a média e não define o limite inferior de normalidade. Estudos posteriores encontraram declínio etário menor; não aplique a oxigênio suplementar, ventilação mecânica, altitude relevante ou gasometrias instáveis.",
          },
        ],
      },
    },
  },
];
