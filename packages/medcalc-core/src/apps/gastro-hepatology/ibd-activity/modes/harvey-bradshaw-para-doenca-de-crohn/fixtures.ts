import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { HarveyBradshawInput, HarveyBradshawResult } from "./schema";

export const hbiBaseInput: HarveyBradshawInput = {
  wellBeingScore: 0,
  abdominalPainScore: 0,
  liquidStoolsPerDay: 0,
  abdominalMassScore: 0,
  hasArthralgia: false,
  hasUveitis: false,
  hasErythemaNodosum: false,
  hasAphthousUlcers: false,
  hasPyodermaGangrenosum: false,
  hasAnalFissure: false,
  hasNewFistula: false,
  hasAbscess: false,
};

export const fixtures: ClinicalFixture<HarveyBradshawInput, HarveyBradshawResult>[] = [
  {
    id: "moderate-crohn-activity",
    label: "Atividade moderada a grave",
    input: {
      ...hbiBaseInput,
      wellBeingScore: 2,
      abdominalPainScore: 2,
      liquidStoolsPerDay: 5,
      hasArthralgia: true,
    },
    expected: {
      title: "Harvey-Bradshaw",
      value: 10,
      unit: "pontos",
      tone: "warning",
      score: 10,
      activity: "moderate-severe",
      complicationCount: 1,
      metrics: [
        { label: "Evacuações líquidas/dia", value: 5 },
        { label: "Complicações", value: 1 },
      ],
      breakdown: [
        { label: "Bem-estar geral", value: 2, points: 2 },
        { label: "Dor abdominal", value: 2, points: 2 },
        { label: "Evacuações líquidas", value: 5, points: 5 },
        { label: "Massa abdominal", value: 0, points: 0 },
        { label: "Artralgia", value: "sim", points: 1 },
        { label: "Uveíte", value: "não", points: 0 },
        { label: "Eritema nodoso", value: "não", points: 0 },
        { label: "Úlceras aftosas", value: "não", points: 0 },
        { label: "Pioderma gangrenoso", value: "não", points: 0 },
        { label: "Fissura anal", value: "não", points: 0 },
        { label: "Nova fístula", value: "não", points: 0 },
        { label: "Abscesso", value: "não", points: 0 },
      ],
      interpretation: {
        severity: "high",
        summary: "Índice Harvey-Bradshaw 10: atividade moderada a grave da doença de Crohn.",
        recommendationLevel: "consider",
        recommendations: [
          "Integre com sintomas objetivos, biomarcadores, endoscopia/imagem e plano de tratamento da doença de Crohn.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O agrupamento NCEPOD deste resultado começa em 8 para atividade moderada a grave. O PCDT brasileiro usa >8 e considera outros achados clínicos.",
          },
          {
            level: "caution",
            message:
              "Febre alta, vômitos persistentes, obstrução, caquexia, irritação peritoneal ou abscesso intra-abdominal exigem avaliação imediata, independentemente do IHB.",
          },
          {
            level: "info",
            message:
              "O IHB usa apenas um dia, pode subestimar atividade e não confirma remissão livre de corticosteroide nem atividade inflamatória objetiva.",
          },
        ],
      },
    },
  },
];
