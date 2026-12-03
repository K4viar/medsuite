import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { NihssAssessmentInput, NihssResult } from "./schema";

export const fixtures: ClinicalFixture<NihssAssessmentInput, NihssResult>[] = [
  {
    id: "nihss-zero",
    label: "NIHSS 0",
    input: {
      item1a: 0,
      item1b: 0,
      item1c: 0,
      item2: 0,
      item3: 0,
      item4: 0,
      item5a: 0,
      item5b: 0,
      item6a: 0,
      item6b: 0,
      item7: 0,
      item8: 0,
      item9: 0,
      item10: 0,
      item11: 0,
    },
    expected: {
      totalScore: 0,
      severity: "Nenhum déficit capturado pelo NIHSS",
      severityBand: "none",
      untestableItems: [],
      guidanceNotes: [
        "Avalie imediatamente se há déficit incapacitante e elegibilidade para reperfusão, independentemente da pontuação NIHSS.",
      ],
      scoreCompleteness: "complete",
      interpretation: {
        severity: "none",
        summary: "Nenhum déficit capturado pelo NIHSS (NIHSS 0).",
        recommendationLevel: "urgent",
        recommendations: [
          "Avalie imediatamente se há déficit incapacitante e elegibilidade para reperfusão, independentemente da pontuação NIHSS.",
        ],
        warnings: [
          {
            level: "caution",
            message: "O NIHSS isoladamente não define trombólise, trombectomia ou outra conduta.",
          },
        ],
      },
    },
  },
];
