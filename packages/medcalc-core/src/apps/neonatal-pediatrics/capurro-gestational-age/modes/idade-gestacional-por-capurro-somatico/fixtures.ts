import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { CapurroSomaticInput, CapurroSomaticResult } from "./schema";

export const fixtures: ClinicalFixture<CapurroSomaticInput, CapurroSomaticResult>[] = [
  {
    id: "term-newborn",
    label: "Capurro somático de termo",
    input: {
      nipple: "flat-large-areola",
      skin: "smooth-peeling",
      ear: "fully-curved",
      breast: "5-to-10-mm",
      plantar: "grooves-anterior-half",
    },
    expected: {
      title: "Capurro somático",
      value: "39+0",
      unit: "semanas+dias",
      tone: "success",
      score: 69,
      gestationalAgeDays: 273,
      completedWeeks: 39,
      remainingDays: 0,
      decimalWeeks: 39,
      maturityBand: "term",
      metrics: [
        { label: "Pontuação", value: 69, unit: "pontos" },
        { label: "Idade em dias", value: 273, unit: "dias" },
        { label: "Idade decimal", value: 39, unit: "semanas" },
      ],
      breakdown: [
        {
          label: "Formação do mamilo",
          value: "10 - aréola pontiaguda > 0,75 cm, borda plana",
          points: 10,
        },
        {
          label: "Textura da pele",
          value: "10 - algo mais grossa, discreta descamação superficial",
          points: 10,
        },
        {
          label: "Forma da orelha",
          value: "24 - pavilhão espesso, encurvado por completo",
          points: 24,
        },
        { label: "Glândula mamária", value: "10 - diâmetro entre 5 e 10 mm", points: 10 },
        { label: "Pregas plantares", value: "15 - sulcos na metade anterior", points: 15 },
      ],
      interpretation: {
        severity: "low",
        summary: "Capurro somático 69 pontos: idade gestacional estimada 39+0 semanas (termo).",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Compare com DUM, ultrassom precoce e dados obstétricos; use o exame neonatal como estimativa quando a datação pré-natal é incerta.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O método é descrito para recém-nascidos de aproximadamente 29 semanas ou mais e deve ser aplicado após exame neonatal padronizado.",
          },
          {
            level: "info",
            message:
              "A fórmula somática produz de 204 a 298 dias. O erro padrão da estimativa no estudo original foi de 9,2 dias.",
          },
          {
            level: "info",
            message:
              "No guia brasileiro do Ministério da Saúde, o Capurro somático é usado quando a DUM não é conhecida; datação obstétrica confiável e ultrassom precoce continuam prioritários.",
          },
        ],
      },
    },
  },
];
