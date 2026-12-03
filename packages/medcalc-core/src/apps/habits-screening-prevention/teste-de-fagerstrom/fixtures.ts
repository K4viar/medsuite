import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { FagerstromInput, FagerstromResult } from "./schema";

export const fixtures: ClinicalFixture<FagerstromInput, FagerstromResult>[] = [
  {
    id: "very-high-dependence",
    label: "Faixa muito elevada de dependência",
    input: {
      timeToFirstCigarette: "within5",
      hardToRefrain: "yes",
      hardestToGiveUp: "firstMorning",
      cigarettesPerDay: "twentyOneToThirty",
      smokesMoreMorning: "yes",
      smokesWhenIll: "no",
    },
    expected: {
      title: "Fagerström",
      value: 8,
      unit: "pontos",
      tone: "warning",
      score: 8,
      dependenceLevel: "muito elevada",
      breakdown: [
        { label: "Após acordar, tempo até o primeiro cigarro", value: "Até 5 minutos", points: 3 },
        { label: "Dificuldade para não fumar em locais proibidos", value: "Sim", points: 1 },
        {
          label: "Qual o cigarro do dia que traz mais satisfação?",
          value: "O primeiro da manhã",
          points: 1,
        },
        { label: "Cigarros por dia", value: "21-30", points: 2 },
        { label: "Fuma mais frequentemente pela manhã", value: "Sim", points: 1 },
        {
          label: "Fuma mesmo doente quando precisa ficar na cama a maior parte do tempo?",
          value: "Não",
          points: 0,
        },
      ],
      interpretation: {
        severity: "none",
        summary: "Fagerström 8/10: faixa muito elevada no escore de dependência à nicotina.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Integre o escore à avaliação clínica (padrão de uso atual, motivação, tentativas anteriores, abstinência e contraindicações); ele não estabelece diagnóstico nem seleciona farmacoterapia ou dose isoladamente.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O FTND é um rastreio ordinal de dependência relacionada ao cigarro. Não mede motivação para parar, risco cardiovascular, gravidade de abstinência individual ou dependência de outros produtos.",
          },
          {
            level: "caution",
            message:
              "No PCDT brasileiro, escore acima de 6 pode sinalizar sintomas desconfortáveis de abstinência, mas não confirma dependência por si só. O protocolo também descreve padrões não capturados, como uso ocasional/irregular, predominante à noite ou interrupção do sono para fumar.",
          },
          {
            level: "caution",
            message:
              "O FTND foi desenvolvido para fumantes adultos de cigarros. Não substitua avaliação específica em adolescentes, ex-fumantes, uso de cigarros eletrônicos, tabaco sem combustão, charutos ou outros produtos; a versão modificada para adolescentes (mFTQ) é um instrumento diferente.",
          },
        ],
      },
    },
  },
];
