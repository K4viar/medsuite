import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { ApgarScoreInput, ApgarScoreResult } from "./schema";

const WARNINGS = [
  {
    level: "info" as const,
    message:
      "O Apgar é uma descrição clínica seriada da transição neonatal, não um diagnóstico isolado.",
  },
  {
    level: "caution" as const,
    message:
      "Não use o escore para iniciar, escolher, manter ou interromper reanimação neonatal; as decisões imediatas dependem principalmente de respiração, frequência cardíaca e tônus, conforme protocolo local.",
  },
  {
    level: "caution" as const,
    message:
      "Um Apgar atribuído durante a reanimação não equivale ao de um recém-nascido que respira espontaneamente; registre as intervenções concomitantes.",
  },
  {
    level: "info" as const,
    message:
      "O escore isolado não diagnostica asfixia nem prediz mortalidade ou desfecho neurológico individual.",
  },
  {
    level: "info" as const,
    message:
      "Registre o Apgar no 1º e 5º minutos para todos os recém-nascidos; se o escore no 5º minuto for <7, repita a cada 5 minutos até 20 minutos.",
  },
  {
    level: "info" as const,
    message:
      "As faixas 0–3, 4–6 e 7–10 no 5º minuto são referências para recém-nascidos a termo e pré-termo tardios; idade gestacional, prematuridade, malformações, medicações e variabilidade entre avaliadores podem alterar os componentes.",
  },
];

export const fixtures: ClinicalFixture<ApgarScoreInput, ApgarScoreResult>[] = [
  {
    id: "apgar-low",
    label: "Apgar baixo",
    description: "Recém-nascido com avaliação inicial baixa.",
    input: {
      timeMinute: 1,
      appearance: 0,
      pulse: 1,
      grimace: 0,
      activity: 1,
      respiration: 1,
    },
    expected: {
      totalScore: 3,
      timeMinute: 1,
      components: {
        appearance: 0,
        pulse: 1,
        grimace: 0,
        activity: 1,
        respiration: 1,
      },
      interpretation: {
        severity: "high",
        summary: "1º minuto: 0–3 — baixo (faixa descritiva; não prognóstica)",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Escore 0–3 (baixo) na avaliação do 1º minuto; documente e reavalie conforme os tempos recomendados, integrando os sinais clínicos. O valor isolado não orienta reanimação nem prediz desfecho individual.",
        ],
        warnings: WARNINGS,
      },
    },
  },
  {
    id: "apgar-moderate",
    label: "Apgar moderado",
    description: "Recém-nascido com alteração moderada.",
    input: {
      timeMinute: 5,
      appearance: 0,
      pulse: 2,
      grimace: 0,
      activity: 1,
      respiration: 1,
    },
    expected: {
      totalScore: 4,
      timeMinute: 5,
      components: {
        appearance: 0,
        pulse: 2,
        grimace: 0,
        activity: 1,
        respiration: 1,
      },
      interpretation: {
        severity: "moderate",
        summary: "5º minuto: 4–6 — moderadamente alterado (referência clínica no 5º minuto)",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Escore 4–6 (moderadamente alterado) na avaliação do 5º minuto; documente e reavalie conforme os tempos recomendados, integrando os sinais clínicos. O valor isolado não orienta reanimação nem prediz desfecho individual.",
        ],
        warnings: WARNINGS,
      },
    },
  },
  {
    id: "apgar-reassuring",
    label: "Apgar tranquilizador",
    description: "Recém-nascido com avaliação tranquilizadora.",
    input: {
      timeMinute: 5,
      appearance: 1,
      pulse: 2,
      grimace: 1,
      activity: 1,
      respiration: 2,
    },
    expected: {
      totalScore: 7,
      timeMinute: 5,
      components: {
        appearance: 1,
        pulse: 2,
        grimace: 1,
        activity: 1,
        respiration: 2,
      },
      interpretation: {
        severity: "none",
        summary: "5º minuto: 7–10 — tranquilizador (referência clínica no 5º minuto)",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Escore 7–10 (tranquilizador) na avaliação do 5º minuto; integre o achado à avaliação clínica e ao contexto neonatal. O valor isolado não orienta reanimação nem prediz desfecho individual.",
        ],
        warnings: WARNINGS,
      },
    },
  },
];
