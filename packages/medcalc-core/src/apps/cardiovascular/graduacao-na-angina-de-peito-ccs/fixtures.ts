import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { CcsAnginaInput, CcsAnginaResult } from "./schema";

export const fixtures: ClinicalFixture<CcsAnginaInput, CcsAnginaResult>[] = [
  {
    id: "ccs-iv",
    label: "CCS IV",
    input: { anginaClass: "IV" },
    expected: {
      title: "CCS angina",
      value: "Classe IV",
      tone: "danger",
      anginaClass: "IV",
      classNumber: 4,
      metrics: [{ label: "Classe CCS", value: 4 }],
      interpretation: {
        severity: "high",
        summary: "Angina em repouso ou com qualquer nível de atividade física.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use a classe CCS junto com estabilidade dos sintomas, ECG/troponina quando indicados e risco cardiovascular global.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Dor torácica nova, progressiva, prolongada ou em repouso exige avaliação clínica urgente.",
          },
          {
            level: "info",
            message:
              "A classe CCS descreve limitação funcional por angina; não confirma doença coronariana e não distingue síndrome crônica de síndrome coronariana aguda.",
          },
        ],
      },
    },
  },
];
