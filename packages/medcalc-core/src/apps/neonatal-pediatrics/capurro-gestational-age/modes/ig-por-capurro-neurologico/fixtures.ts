import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { CapurroNeurologicInput, CapurroNeurologicResult } from "./schema";

export const fixtures: ClinicalFixture<CapurroNeurologicInput, CapurroNeurologicResult>[] = [
  {
    id: "term-estimate",
    label: "Capurro somatoneurológico de termo",
    input: {
      skin: "smooth-peeling",
      ear: "upper-curved",
      breast: "5-to-10-mm",
      plantar: "grooves-anterior-half",
      scarf: "midline",
      headDrop: "about-180",
    },
    expected: {
      title: "Capurro somatoneurológico",
      value: "38+5",
      unit: "semanas+dias",
      tone: "success",
      score: 71,
      gestationalAgeDays: 271,
      completedWeeks: 38,
      remainingDays: 5,
      decimalWeeks: 38.7,
      maturityBand: "term",
      metrics: [
        { label: "Pontuação", value: 71, unit: "pontos" },
        { label: "Idade em dias", value: 271, unit: "dias" },
        { label: "Idade decimal", value: 38.7, unit: "semanas" },
      ],
      breakdown: [
        {
          label: "Textura da pele",
          value: "10 - algo mais grossa, discreta descamação superficial",
          points: 10,
        },
        {
          label: "Forma da orelha",
          value: "16 - pavilhão encurvado em toda a borda superior",
          points: 16,
        },
        { label: "Glândula mamária", value: "10 - diâmetro entre 5 e 10 mm", points: 10 },
        { label: "Pregas plantares", value: "15 - sulcos na metade anterior", points: 15 },
        { label: "Sinal do xale", value: "12 - cotovelo na linha média", points: 12 },
        { label: "Queda da cabeça", value: "8 - ângulo cérvico-torácico de 180°", points: 8 },
      ],
      interpretation: {
        severity: "low",
        summary:
          "Capurro somatoneurológico 71 pontos: idade gestacional estimada 38+5 semanas (termo).",
        recommendationLevel: "not-applicable",
        recommendations: [
          "O manual do Ministério da Saúde admite o exame em recém-nascido saudável após 6 horas e apresenta o quadro às 24 horas. No estudo original, os autores indicaram esta variante após 12 horas. Compare a estimativa com a datação obstétrica.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O componente neurológico pode ser distorcido por sedação, hipóxia, hipotonia, convulsões, lesão neurológica ou instabilidade neonatal.",
          },
          {
            level: "info",
            message:
              "A fórmula somatoneurológica produz de 200 a 309 dias. O erro padrão da estimativa no estudo original foi de 8,4 dias.",
          },
          {
            level: "info",
            message:
              "O guia brasileiro do Ministério da Saúde prioriza o Capurro somático quando a DUM é desconhecida; esta variante histórica não substitui datação obstétrica confiável.",
          },
        ],
      },
    },
  },
];
