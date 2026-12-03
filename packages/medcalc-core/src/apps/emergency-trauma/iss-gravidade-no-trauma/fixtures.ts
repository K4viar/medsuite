import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { IssInput, IssResult } from "./schema";

export const fixtures: ClinicalFixture<IssInput, IssResult>[] = [
  {
    id: "very-severe-trauma",
    label: "Trauma multirregional",
    input: {
      headNeckAis: 5,
      faceAis: 0,
      chestAis: 4,
      abdomenPelvisAis: 3,
      extremitiesPelvicGirdleAis: 2,
      externalAis: 1,
    },
    expected: {
      title: "ISS",
      value: 50,
      unit: "pontos",
      tone: "danger",
      score: 50,
      severityBand: "very-severe",
      metrics: [
        { label: "Classificação", value: "trauma muito grave" },
        { label: "Maiores regiões AIS", value: "Cabeça/pescoço 5, Tórax 4, Abdome/pelve 3" },
      ],
      breakdown: [
        { label: "Cabeça/pescoço", value: 5, points: 25 },
        { label: "Face", value: 0, points: 0 },
        { label: "Tórax", value: 4, points: 16 },
        { label: "Abdome/pelve", value: 3, points: 9 },
        { label: "Extremidades/cintura pélvica", value: 2, points: 0 },
        { label: "Externo", value: 1, points: 0 },
      ],
      interpretation: {
        severity: "high",
        summary: "ISS 50: trauma muito grave.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use apenas quando as lesões já foram codificadas por AIS; o módulo não atribui códigos AIS a partir de descrições clínicas.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A codificação AIS completa é uma taxonomia específica; informar severidades incorretas altera diretamente o ISS.",
          },
          {
            level: "caution",
            message:
              "O ISS é um índice anatômico e não deve ser usado isoladamente para triagem ou conduta; combine-o com avaliação fisiológica, idade, comorbidades e contexto do trauma.",
          },
          {
            level: "info",
            message:
              "ISS 75 representa pontuação máxima; pode decorrer de AIS 6 ou de três regiões AIS 5 e não deve ser lido isoladamente como óbito certo.",
          },
        ],
      },
    },
  },
];
