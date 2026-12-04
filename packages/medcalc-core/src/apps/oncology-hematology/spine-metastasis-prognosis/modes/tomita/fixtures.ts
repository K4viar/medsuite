import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { TomitaInput, TomitaResult } from "./schema";

export const fixtures: ClinicalFixture<TomitaInput, TomitaResult>[] = [
  {
    id: "poor-prognosis-metastasis",
    label: "Metástases extensas com tumor rápido",
    input: { primaryTumorGrowthPoints: 4, visceralMetastasesPoints: 4, boneMetastasesPoints: 2 },
    expected: {
      title: "Tomita",
      value: 10,
      unit: "pontos",
      tone: "danger",
      score: 10,
      strategyBand: "supportive",
      metrics: [
        {
          label: "Estratégia histórica do artigo original",
          value: "suporte/controle de sintomas (estratégia histórica)",
        },
      ],
      breakdown: [
        { label: "Crescimento do tumor primário", value: 4, points: 4 },
        { label: "Metástases viscerais", value: 4, points: 4 },
        { label: "Metástases ósseas", value: 2, points: 2 },
      ],
      interpretation: {
        severity: "high",
        summary: "Tomita 10/10: suporte/controle de sintomas (estratégia histórica).",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use como apoio prognóstico em metástase vertebral junto com estabilidade, neurologia, terapias sistêmicas e objetivos do paciente.",
          "Correlacione com instabilidade mecânica (SINS), extensão epidural/neurológica (ESCC), radiossensibilidade, controle sistêmico e objetivos do paciente em decisão multidisciplinar.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O escore não substitui avaliação cirúrgica oncológica; categorias de tumor primário devem ser mapeadas corretamente antes do uso.",
          },
          {
            level: "caution",
            message:
              "As faixas de estratégia derivam do estudo cirúrgico original de 2001 e não são uma indicação contemporânea de cirurgia, radioterapia ou apenas suporte; terapias sistêmicas atuais podem alterar o prognóstico.",
          },
          {
            level: "danger",
            message:
              "Suspeita de compressão medular, déficit neurológico progressivo ou instabilidade é uma prioridade clínica e exige avaliação urgente; o Tomita não faz essa triagem.",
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
