import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { TokuhashiInput, TokuhashiResult } from "./schema";

export const fixtures: ClinicalFixture<TokuhashiInput, TokuhashiResult>[] = [
  {
    id: "favorable-spinal-metastasis",
    label: "Doença metastática espinhal favorável",
    input: {
      performanceStatusPoints: 2,
      extraspinalBoneMetastasesPoints: 2,
      vertebralBodyMetastasesPoints: 2,
      visceralMetastasesPoints: 2,
      primaryTumorPoints: 5,
      spinalCordPalsyPoints: 2,
    },
    expected: {
      title: "Tokuhashi revisado",
      value: 15,
      unit: "pontos",
      tone: "success",
      score: 15,
      prognosisBand: "long",
      metrics: [
        {
          label: "Faixa prognóstica histórica",
          value: "sobrevida provável >=1 ano (faixa histórica)",
        },
      ],
      breakdown: [
        { label: "Condição geral", value: 2, points: 2 },
        { label: "Metástases ósseas extraespinhais", value: 2, points: 2 },
        { label: "Metástases vertebrais", value: 2, points: 2 },
        { label: "Metástases viscerais", value: 2, points: 2 },
        { label: "Tumor primário", value: 5, points: 5 },
        { label: "Paresia medular", value: 2, points: 2 },
      ],
      interpretation: {
        severity: "low",
        summary: "Tokuhashi 15/15: sobrevida provável >=1 ano (faixa histórica).",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use como apoio prognóstico em metástase vertebral junto com oncologia, radioterapia, estabilidade, neurologia e preferências do paciente.",
          "Correlacione com instabilidade mecânica (SINS), extensão epidural/neurológica (ESCC), radiossensibilidade, controle sistêmico e objetivos do paciente antes de qualquer decisão terapêutica.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A pontuação do tumor primário resume grupos prognósticos do Tokuhashi revisado; confirme o grupo oncológico antes de planejar cirurgia.",
          },
          {
            level: "caution",
            message:
              "As faixas de sobrevida são do estudo revisado de 2005 e podem não estar calibradas para terapias oncológicas atuais; não use o escore isoladamente para limitar cirurgia, radioterapia ou tratamento sistêmico.",
          },
          {
            level: "danger",
            message:
              "Suspeita de compressão medular, déficit neurológico progressivo ou instabilidade é uma prioridade clínica e exige avaliação urgente; o Tokuhashi não faz essa triagem.",
          },
          {
            level: "caution",
            message:
              "Se algum domínio estiver desconhecido ou incompleto, não estime o ponto: não atrase avaliação urgente nem complete o escore às custas do cuidado clínico.",
          },
        ],
      },
    },
  },
];
