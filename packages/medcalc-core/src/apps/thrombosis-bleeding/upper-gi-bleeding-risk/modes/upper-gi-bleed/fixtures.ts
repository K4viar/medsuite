import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { UpperGiBleedInput, UpperGiBleedResult } from "./schema";

export const fixtures: ClinicalFixture<UpperGiBleedInput, UpperGiBleedResult>[] = [
  {
    id: "very-low-risk",
    label: "GBS 0",
    input: {
      ageYears: 40,
      bun: { value: 14, unit: "bun-mg-dl" },
      hemoglobin: 13.5,
      sex: "male",
      systolicBloodPressure: 120,
      pulse: 80,
      melena: false,
      syncope: false,
      hepaticDisease: false,
      cardiacFailure: false,
    },
    expected: {
      score: 0,
      riskBand: "very-low",
      components: {
        bun: 0,
        hemoglobin: 0,
        systolicBloodPressure: 0,
        pulse: 0,
        melena: 0,
        syncope: 0,
        hepaticDisease: 0,
        cardiacFailure: 0,
      },
      bunUreaMmolL: 5,
      interpretation: {
        severity: "low",
        summary: "Glasgow-Blatchford 0: faixa de risco muito baixo (0–1).",
        recommendationLevel: "consider",
        recommendations: [
          "Diretrizes internacionais permitem considerar manejo ambulatorial com endoscopia ambulatorial quando o paciente está estável e não há outro motivo para internação.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O GBS é pré-endoscópico e não substitui ressuscitação, avaliação de choque, anticoagulação, cirrose, sangramento maciço ou julgamento gastroenterológico.",
          },
        ],
      },
    },
  },
];
