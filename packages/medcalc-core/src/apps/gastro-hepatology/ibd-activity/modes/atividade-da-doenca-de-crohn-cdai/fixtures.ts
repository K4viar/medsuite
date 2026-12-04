import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { CdaiInput, CdaiResult } from "./schema";

export const fixtures: ClinicalFixture<CdaiInput, CdaiResult>[] = [
  {
    id: "active-crohn-disease",
    label: "Doença de Crohn clinicamente ativa",
    input: {
      isAdult: true,
      liquidStoolsSevenDays: 21,
      abdominalPainSevenDaySum: 10,
      wellbeingSevenDaySum: 12,
      complicationsCount: 2,
      hasAntidiarrhealUse: true,
      abdominalMass: "questionable",
      sex: "female",
      hematocritPercent: 36,
      currentWeightKg: 60,
      standardWeightKg: 70,
    },
    expected: {
      title: "CDAI",
      value: 316.3,
      unit: "pontos",
      tone: "danger",
      score: 316.3,
      activityBand: "moderate-severe",
      interpretation: {
        severity: "high",
        summary: "CDAI 316.3: atividade moderada a grave.",
        recommendationLevel: "recommend",
        recommendations: [
          "Use preferencialmente com diário de sete dias completo e avaliação objetiva de inflamação quando indicada.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O CDAI segue ECCO–ESGAR: remissão abaixo de 150 e atividade leve a partir de 150. A faixa moderada a grave começa em 220, conforme o limiar da FDA. A convenção histórica de Best inclui 150 na remissão.",
          },
          {
            level: "caution",
            message:
              "Esta implementação do CDAI clássico é restrita a adultos e não deve ser extrapolada para crianças.",
          },
          {
            level: "info",
            message:
              "CDAI correlaciona-se pouco com inflamação objetiva e é menos preciso em doença fistulizante/estenosante, estoma ou ressecção ileocolônica extensa.",
          },
        ],
      },
    },
  },
];
