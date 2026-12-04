import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { HeartScoreInput, HeartScoreResult } from "./schema";

const GENERAL_WARNING =
  "Não use o HEART Score de forma isolada; integre ECG, troponina do laboratório local e julgamento clínico.";
const TROPONIN_WARNING =
  "Esta versão usa as categorias da troponina convencional. Troponina de alta sensibilidade exige pontos de corte e deltas específicos do ensaio.";

export const fixtures: ClinicalFixture<HeartScoreInput, HeartScoreResult>[] = [
  {
    id: "heart-score-low-risk",
    label: "Low risk",
    description: "HEART 0-3 com baixo risco de MACE.",
    input: {
      history: 1,
      ecg: 1,
      age: 1,
      riskFactors: 0,
      troponin: 0,
    },
    expected: {
      score: 3,
      riskBand: "low",
      components: {
        history: 1,
        ecg: 1,
        age: 1,
        riskFactors: 0,
        troponin: 0,
      },
      interpretation: {
        severity: "low",
        summary: "Baixo risco (0-3 pontos; ~1,7% em 6 semanas)",
        recommendationLevel: "consider",
        recommendations: [
          "Baixo risco. O escore pode apoiar alta precoce quando ECG, troponina seriada, contexto clínico e protocolo local forem concordantes.",
        ],
        warnings: [
          { level: "caution", message: GENERAL_WARNING },
          { level: "info", message: TROPONIN_WARNING },
        ],
      },
    },
  },
  {
    id: "heart-score-moderate-risk",
    label: "Moderate risk",
    description: "HEART 4-6 com necessidade de observação.",
    input: {
      history: 2,
      ecg: 0,
      age: 1,
      riskFactors: 0,
      troponin: 1,
    },
    expected: {
      score: 4,
      riskBand: "moderate",
      components: {
        history: 2,
        ecg: 0,
        age: 1,
        riskFactors: 0,
        troponin: 1,
      },
      interpretation: {
        severity: "moderate",
        summary: "Risco moderado (4-6 pontos; ~12-17% em 6 semanas)",
        recommendationLevel: "recommend",
        recommendations: [
          "Risco moderado. O escore apoia observação, troponinas seriadas e avaliação cardiológica conforme o contexto.",
        ],
        warnings: [
          { level: "caution", message: GENERAL_WARNING },
          { level: "info", message: TROPONIN_WARNING },
        ],
      },
    },
  },
  {
    id: "heart-score-high-risk",
    label: "High risk",
    description: "HEART 7-10 com alto risco de MACE.",
    input: {
      history: 2,
      ecg: 2,
      age: 1,
      riskFactors: 1,
      troponin: 1,
    },
    expected: {
      score: 7,
      riskBand: "high",
      components: {
        history: 2,
        ecg: 2,
        age: 1,
        riskFactors: 1,
        troponin: 1,
      },
      interpretation: {
        severity: "high",
        summary: "Alto risco (7-10 pontos; ~50-65% em 6 semanas)",
        recommendationLevel: "urgent",
        recommendations: [
          "Alto risco. O escore apoia avaliação cardiológica urgente e condução em ambiente monitorado conforme protocolo institucional.",
        ],
        warnings: [
          { level: "danger", message: GENERAL_WARNING },
          { level: "info", message: TROPONIN_WARNING },
        ],
      },
    },
  },
];
