import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { AldreteInput, AldreteResult } from "./schema";

export const fixtures: ClinicalFixture<AldreteInput, AldreteResult>[] = [
  {
    id: "ready-range",
    label: "Aldrete 10",
    input: {
      activity: "movesFourExtremities",
      respiration: "deepBreathAndCough",
      circulation: "bpWithin20Percent",
      consciousness: "fullyAwake",
      oxygenation: "saturationAbove92RoomAir",
    },
    expected: {
      title: "Aldrete-Kroulik",
      value: 10,
      unit: "pontos",
      tone: "info",
      score: 10,
      maxScore: 10,
      isAtOrAbovePhaseOneThreshold: true,
      breakdown: [
        {
          label: "Atividade",
          value: "Move quatro extremidades voluntariamente ou ao comando",
          points: 2,
        },
        { label: "Respiração", value: "Respira profundamente e tosse livremente", points: 2 },
        { label: "Circulação", value: "PA dentro de ±20% do pré-anestésico", points: 2 },
        { label: "Consciência", value: "Completamente acordado", points: 2 },
        { label: "Oxigenação", value: "SpO₂ >92% em ar ambiente", points: 2 },
      ],
      interpretation: {
        severity: "none",
        summary:
          "Escore 10: atingiu o limiar usual (≥9) de prontidão para transferência da fase I da SRPA; não autoriza alta isoladamente.",
        recommendationLevel: "consider",
        recommendations: [
          "Confirme via aérea e reflexos protetores, ventilação/oxigenação, estabilidade cardiovascular, consciência, dor, náusea/vômito, temperatura e sangramento conforme o protocolo local.",
          "Antes de transferir ou dar alta, confirme os critérios institucionais e a decisão do anestesiologista; após bloqueio neuroaxial, avalie a regressão do bloqueio (por exemplo, Bromage).",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A pontuação é apenas um componente: a transferência/alta depende de critérios clínicos, protocolo local e decisão do anestesiologista; o Aldrete não substitui PADSS para prontidão domiciliar.",
          },
          {
            level: "info",
            message:
              "Versão modificada adulta: substitui cor por SpO₂. O item 0 usa SpO₂ ≤90% apesar de O₂, conforme a tabela SBA/WFSA 2025; pediatria requer adaptação validada e o protocolo local pode usar <90%.",
          },
        ],
      },
    },
  },
];
