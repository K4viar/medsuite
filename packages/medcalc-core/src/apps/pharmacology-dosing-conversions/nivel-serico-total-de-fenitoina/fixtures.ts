import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { PhenytoinLevelInput, PhenytoinLevelResult } from "./schema";

export const fixtures: Array<ClinicalFixture<PhenytoinLevelInput, PhenytoinLevelResult>> = [
  {
    id: "phenytoin-hypoalbuminemia",
    label: "Adulto com hipoalbuminemia",
    description:
      "O total normalizado é exibido apenas como estimativa e exige dosagem livre para classificação.",
    input: {
      ageYears: 68,
      measuredTotalLevelMcgMl: 15,
      albuminGdl: 2,
      renalFailureOrUremia: false,
      hasHepaticDisease: false,
      isPregnant: false,
      isCriticallyIll: false,
      hasProteinBindingDisplacerOrAlteration: false,
    },
    expected: {
      title: "Estimativa de total normalizado",
      value: 23.1,
      unit: "mcg/mL",
      tone: "warning",
      correctedLevelMcgMl: 23.1,
      rawCorrectedLevelMcgMl: 23.076923076923077,
      albuminCoefficient: 0.275,
      correctionApplied: true,
      requiresFreeLevel: true,
      levelBand: "free-level-required",
      metrics: [
        { label: "Total medido", value: 15, unit: "mcg/mL" },
        { label: "Albumina", value: 2, unit: "g/dL" },
        { label: "Coeficiente", value: 0.275 },
      ],
      breakdown: [
        { label: "Denominador", value: 0.65 },
        { label: "Faixa usual total", value: "10-20", unit: "mcg/mL" },
        { label: "Classificação", value: "nível livre necessário" },
        { label: "Contextos de ligação", value: "hipoalbuminemia" },
      ],
      interpretation: {
        severity: "moderate",
        summary:
          "Total normalizado estimado em 23.1 mcg/mL. Há hipoalbuminemia; não classifique a exposição como terapêutica ou tóxica sem nível livre.",
        recommendationLevel: "recommend",
        recommendations: [
          "Obtenha fenitoína livre e baseie a decisão de dose no nível livre, nos sintomas e no horário da coleta.",
          "Não ajuste a dose apenas pela estimativa do total normalizado.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Equações de correção estimam a exposição livre indiretamente e podem divergir de forma clinicamente relevante da fenitoína livre medida.",
          },
          {
            level: "danger",
            message:
              "Em alteração de ligação proteica, a concentração total estimada não deve receber classificação terapêutica ou tóxica isoladamente.",
          },
          {
            level: "caution",
            message:
              "Divergência brasileira: o material de monitorização do CFF exemplifica o coeficiente tradicional 0,2 para hipoalbuminemia, enquanto esta estimativa usa 0,275 (Cheng 2016) ou 0,2 com ClCr documentada <20 mL/min e albumina <3,2 g/dL. Não combine equações; quando a ligação está alterada, a fenitoína livre medida é a referência.",
          },
        ],
      },
    },
  },
];
