import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { EstimatedAverageGlucoseInput, EstimatedAverageGlucoseResult } from "./schema";

export const fixtures: ClinicalFixture<
  EstimatedAverageGlucoseInput,
  EstimatedAverageGlucoseResult
>[] = [
  {
    id: "hba1c-seven-percent",
    label: "HbA1c 7%",
    input: { hba1cPercent: 7 },
    expected: {
      title: "Glicemia média estimada",
      value: 154,
      unit: "mg/dL",
      tone: "info",
      eAGMgDl: 154,
      eAGMmolL: 8.6,
      metrics: [{ label: "Glicemia média estimada", value: 8.6, unit: "mmol/L" }],
      interpretation: {
        severity: "none",
        summary: "HbA1c 7% corresponde a glicemia média estimada de 154 mg/dL.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Interprete a HbA1c junto com contexto clínico, anemia, hemoglobinopatias, doença renal e perfil de automonitorização.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A equação ADAG estima média populacional e pode divergir da glicose medida em indivíduos específicos.",
          },
          {
            level: "info",
            message:
              "Este cálculo não classifica controle glicêmico nem define uma meta individual de HbA1c.",
          },
        ],
      },
    },
  },
];
