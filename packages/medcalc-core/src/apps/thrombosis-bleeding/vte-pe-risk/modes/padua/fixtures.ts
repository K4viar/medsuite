import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { PaduaInput, PaduaResult } from "./schema";

export const fixtures: ClinicalFixture<PaduaInput, PaduaResult>[] = [
  {
    id: "high-risk-medical-inpatient",
    label: "Paciente clínico internado de alto risco",
    input: {
      activeCancer: true,
      previousVte: false,
      reducedMobility: true,
      thrombophilia: false,
      recentTraumaOrSurgery: false,
      ageYears: 75,
      heartOrRespFailure: true,
      acuteMiOrStroke: false,
      acuteInfectionOrRheum: true,
      bmi: 32,
      hormonalTherapy: false,
    },
    expected: {
      title: "Padua",
      value: 10,
      unit: "pontos",
      tone: "danger",
      score: 10,
      isHighRisk: true,
      metrics: [{ label: "Estrato", value: "alto risco (≥4)" }],
      breakdown: [
        { label: "Câncer ativo", value: "sim", points: 3 },
        { label: "TEV prévio", value: "não", points: 0 },
        { label: "Mobilidade reduzida", value: "sim", points: 3 },
        { label: "Trombofilia conhecida", value: "não", points: 0 },
        { label: "Trauma/cirurgia recente", value: "não", points: 0 },
        { label: "Idade ≥70 anos", value: "75 anos", points: 1 },
        { label: "Insuficiência cardíaca/respiratória", value: "sim", points: 1 },
        { label: "IAM ou AVC agudo", value: "não", points: 0 },
        { label: "Infecção/reumatologia aguda", value: "sim", points: 1 },
        { label: "IMC ≥30 kg/m²", value: "32 kg/m²", points: 1 },
        { label: "Terapia hormonal", value: "não", points: 0 },
      ],
      interpretation: {
        severity: "high",
        summary: "Padua ≥4: alto risco de TEV em paciente clínico internado.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use com avaliação formal de risco de sangramento, contraindicações e protocolo institucional de profilaxia de TEV.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O escore se aplica a pacientes clínicos hospitalizados e não substitui julgamento clínico.",
          },
        ],
      },
    },
  },
];
