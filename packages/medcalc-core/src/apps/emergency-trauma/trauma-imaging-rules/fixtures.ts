import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { TraumaImagingRulesInput, TraumaImagingRulesResult } from "./schema";

export const fixtures: ClinicalFixture<TraumaImagingRulesInput, TraumaImagingRulesResult>[] = [
  {
    id: "ct-head-age-high-risk",
    label: "Canadian CT Head age criterion",
    input: {
      mode: "canadian-ct-head",
      ageYears: 65,
      gcsAtPresentation: 15,
      minorHeadInjuryWithin24Hours: true,
      traumaIsPrimaryEvent: true,
      witnessedLocAmnesiaOrDisorientation: true,
      gcsLessThan15At2Hours: false,
      suspectedOpenOrDepressedSkullFracture: false,
      basalSkullSigns: false,
      vomitingEpisodes: 0,
      retrogradeAmnesiaMinutes: 0,
      dangerousMechanism: false,
      anticoagulantOrRelevantAntiplatelet: false,
      knownCoagulopathy: false,
      postTraumaticSeizure: false,
      penetratingSkullInjury: false,
      acuteFocalNeurologicDeficit: false,
      unstableVitalSignsOrMajorTrauma: false,
      returningForReassessment: false,
      pregnant: false,
    },
    expected: {
      mode: "canadian-ct-head",
      isApplicable: true,
      recommendation: "image",
      summary: "Imagem indicada pela regra.",
      triggeredCriteria: ["Idade >= 65 anos"],
      inapplicabilityReasons: [],
      limitations: [
        "Aplica-se a trauma craniano menor e contuso nas primeiras 24 horas, idade >= 16 anos, GCS 13-15 e perda de consciência testemunhada, amnésia definida ou desorientação testemunhada.",
        "Fratura craniana aberta ou deprimida evidente exige avaliação direta.",
        "Sinais de base incluem hemotímpano, olhos de guaxinim, otorreia/rinorreia liquórica e sinal de Battle.",
        "Evento primário não traumático, lesão penetrante, déficit focal agudo, instabilidade/trauma maior, anticoagulação/coagulopatia, convulsão antes da avaliação, reavaliação e gestação tornam esta implementação da CCHR não aplicável.",
      ],
      interpretation: {
        severity: "high",
        summary: "Imagem indicada pela regra.",
        recommendationLevel: "recommend",
        recommendations: ["Critérios acionados: Idade >= 65 anos."],
        warnings: [
          {
            level: "caution",
            message:
              "Aplica-se a trauma craniano menor e contuso nas primeiras 24 horas, idade >= 16 anos, GCS 13-15 e perda de consciência testemunhada, amnésia definida ou desorientação testemunhada.",
          },
          {
            level: "caution",
            message: "Fratura craniana aberta ou deprimida evidente exige avaliação direta.",
          },
          {
            level: "caution",
            message:
              "Sinais de base incluem hemotímpano, olhos de guaxinim, otorreia/rinorreia liquórica e sinal de Battle.",
          },
          {
            level: "caution",
            message:
              "Evento primário não traumático, lesão penetrante, déficit focal agudo, instabilidade/trauma maior, anticoagulação/coagulopatia, convulsão antes da avaliação, reavaliação e gestação tornam esta implementação da CCHR não aplicável.",
          },
        ],
      },
    },
  },
];
