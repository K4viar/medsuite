import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { GraceInput, GraceResult } from "./schema";

export const fixtures: ClinicalFixture<GraceInput, GraceResult>[] = [
  {
    id: "high-risk-acs",
    label: "SCA com hipotensão, Killip II e desvio de ST",
    input: {
      ageYears: 72,
      heartRateBpm: 110,
      systolicBpMmHg: 95,
      creatinineMgDl: 1.6,
      killipClass: 2,
      hasCardiacArrestAtAdmission: false,
      hasStSegmentDeviation: true,
      hasElevatedCardiacMarkers: true,
    },
    expected: {
      title: "GRACE",
      value: 227,
      unit: "pontos",
      tone: "danger",
      score: 227,
      rawScore: 227,
      riskBand: "high",
      metrics: [
        { label: "Risco intrahospitalar", value: ">3%" },
        { label: "Categoria", value: "alto risco" },
      ],
      breakdown: [
        { label: "Idade", value: 72, unit: "anos", points: 75 },
        { label: "Frequência cardíaca", value: 110, unit: "bpm", points: 24 },
        { label: "Pressão sistólica", value: 95, unit: "mmHg", points: 53 },
        { label: "Creatinina", value: 1.6, unit: "mg/dL", points: 13 },
        { label: "Killip", value: 2, points: 20 },
        { label: "Parada cardíaca na admissão", value: "não", points: 0 },
        { label: "Desvio do segmento ST", value: "sim", points: 28 },
        { label: "Marcadores cardíacos elevados", value: "sim", points: 14 },
      ],
      interpretation: {
        severity: "high",
        summary: "GRACE 227: alto risco de mortalidade intrahospitalar (>3%).",
        recommendationLevel: "recommend",
        recommendations: [
          "Na SCA sem supradesnível, GRACE >140 é critério de alto risco na SBC 2021 e na ESC 2023: considere estratégia invasiva durante a internação e avaliação para angiografia precoce (até 24 horas), integrada aos demais critérios clínicos.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Este módulo implementa a pontuação GRACE intrahospitalar inicial; não calcula os modelos pós-alta/6 meses/GRACE 2.0.",
          },
          {
            level: "info",
            message:
              "A ACC/AHA 2025 apresenta o GRACE 2.0 para a estratificação atual. Os pontos e as faixas deste módulo são do modelo original intrahospitalar e não são intercambiáveis com o resultado do GRACE 2.0.",
          },
          {
            level: "caution",
            message:
              "Não use o GRACE como ferramenta diagnóstica nem como decisão isolada. Instabilidade hemodinâmica, isquemia persistente, arritmia grave ou outras características de muito alto risco exigem a via de cuidado imediata, independentemente do escore.",
          },
        ],
      },
    },
  },
];
