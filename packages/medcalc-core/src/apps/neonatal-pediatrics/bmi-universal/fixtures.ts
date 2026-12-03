import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { BmiUniversalInput, BmiUniversalResult } from "./schema";

export const fixtures: ClinicalFixture<BmiUniversalInput, BmiUniversalResult>[] = [
  {
    id: "who-infant-bmi",
    label: "WHO lactente",
    description: "WHO: menino, 6 meses; LMS -0.1913 / 17.3422 / 0.08234 da planilha oficial.",
    input: {
      weightKg: 7.5,
      heightCm: 67,
      sex: "M",
      ageMonths: 6,
      population: "standard",
      chartType: "bmi",
    },
    expected: {
      ageMonths: 6,
      isPediatric: true,
      bmi: 16.707507239919803,
      measurementValue: 16.707507239919803,
      chartType: "bmi",
      population: "standard",
      growth: {
        value: 16.707507239919803,
        zScore: -0.4544324528482348,
        percentile: 32.47588224789073,
        measurementType: "bmi",
        population: "standard",
        isValid: true,
        dataSource: "WHO",
      },
      classification: {
        status: "unknown",
        label: "Percentil de IMC sem categoria CDC",
      },
      interpretation: {
        severity: "none",
        summary: "Percentil de IMC sem categoria CDC. Percentil estimado: P32. Fonte: WHO.",
        recommendationLevel: "consider",
        recommendations: [
          "Interpretar o resultado com a referência WHO.",
          "Correlacionar o percentil de IMC com evolução clínica e alimentar.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Antes dos 2 anos, o CDC recomenda peso para comprimento deitado na avaliação nutricional. A curva OMS de IMC disponível aqui é descritiva.",
          },
        ],
      },
    },
  },
  {
    id: "adult-bmi",
    label: "Adulto com sobrepeso",
    input: {
      weightKg: 82,
      heightCm: 172,
      sex: "F",
      ageMonths: 240,
      population: "standard",
      chartType: "bmi",
    },
    expected: {
      ageMonths: 240,
      isPediatric: false,
      bmi: 27.717685235262305,
      measurementValue: 27.717685235262305,
      chartType: "bmi",
      population: "standard",
      growth: null,
      classification: {
        status: "overweight",
        label: "Sobrepeso",
      },
      interpretation: {
        severity: "moderate",
        summary: "Sobrepeso. Fonte: CDC, IMC adulto.",
        recommendationLevel: "consider",
        recommendations: ["Associar a classificação do IMC a comorbidades e contexto metabólico."],
        warnings: [],
      },
    },
  },
];
