import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { ChildPughInput, ChildPughResult } from "./schema";

export const fixtures: ClinicalFixture<ChildPughInput, ChildPughResult>[] = [
  {
    id: "decompensated-cirrhosis-child-c",
    label: "Cirrose descompensada Child C",
    input: {
      bilirubinMgDl: 3.2,
      albuminGdl: 2.7,
      inr: 2,
      ascites: "moderate-severe",
      encephalopathy: "grade-1-2",
    },
    expected: {
      title: "Child-Pugh",
      value: 13,
      unit: "pontos",
      tone: "danger",
      score: 13,
      childPughClass: "C",
      metrics: [{ label: "Classe", value: "classe C" }],
      breakdown: [
        { label: "Bilirrubina", value: 3.2, unit: "mg/dL", points: 3 },
        { label: "Albumina", value: 2.7, unit: "g/dL", points: 3 },
        { label: "INR", value: 2, points: 2 },
        { label: "Ascite", value: "moderate-severe", points: 3 },
        { label: "Encefalopatia", value: "grade-1-2", points: 2 },
      ],
      interpretation: {
        severity: "high",
        summary: "Child-Pugh 13/15: classe C.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Interprete a classe em conjunto com MELD 3.0, etiologia, descompensações e avaliação hepatológica ou transplantadora quando aplicável.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Julgue a ascite pela intensidade e pelo controle com medicamentos. Classifique a encefalopatia pelo grau atual.",
          },
          {
            level: "info",
            message:
              "Esta é a variante padrão com INR e bilirrubina total; variantes com pontos de corte próprios para doenças colestáticas não são calculadas.",
          },
        ],
      },
    },
  },
];
