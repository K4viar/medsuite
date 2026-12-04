import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { RockallInput, RockallResult } from "./schema";

export const fixtures: ClinicalFixture<RockallInput, RockallResult>[] = [
  {
    id: "pre-endoscopy-subtotal",
    label: "Rockall pré-endoscópico sem inventar achados endoscópicos",
    input: {
      phase: "pre-endoscopy",
      isAdult: true,
      age: "60-79",
      shock: "tachycardia",
      comorbidity: "cardiac-or-major",
    },
    expected: {
      title: "Rockall pré-endoscópico",
      value: 4,
      unit: "pontos",
      tone: "info",
      phase: "pre-endoscopy",
      preEndoscopyScore: 4,
      riskBand: "not-classified",
      metrics: [{ label: "Etapa", value: "sem dados endoscópicos" }],
      breakdown: [
        { label: "Idade", value: "60-79 anos", points: 1 },
        { label: "Choque", value: "Taquicardia (FC ≥100 bpm e PAS ≥100 mmHg)", points: 1 },
        {
          label: "Comorbidade",
          value: "Insuficiência cardíaca, cardiopatia isquêmica ou comorbidade maior",
          points: 2,
        },
      ],
      interpretation: {
        severity: "none",
        summary:
          "Rockall pré-endoscópico 4/7: subtotal prognóstico sem classificação de alta segura.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Para identificar pacientes de muito baixo risco antes da endoscopia, diretrizes atuais recomendam o Glasgow-Blatchford.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Não extrapole as faixas do Rockall completo para este subtotal nem preencha diagnóstico ou estigmas ainda desconhecidos.",
          },
        ],
      },
    },
  },
  {
    id: "high-risk-complete",
    label: "Rockall completo no grupo prognóstico alto original",
    input: {
      phase: "complete",
      isAdult: true,
      age: "80-plus",
      shock: "hypotension",
      comorbidity: "renal-liver-metastatic",
      diagnosis: "upper-gi-malignancy",
      stigmata: "major",
    },
    expected: {
      title: "Rockall completo",
      value: 11,
      unit: "pontos",
      tone: "danger",
      phase: "complete",
      preEndoscopyScore: 7,
      completeScore: 11,
      riskBand: "high",
      metrics: [{ label: "Rockall pré-endoscópico", value: 7, unit: "pontos" }],
      breakdown: [
        { label: "Idade", value: "≥80 anos", points: 2 },
        { label: "Choque", value: "Hipotensão (PAS <100 mmHg)", points: 2 },
        {
          label: "Comorbidade",
          value: "Insuficiência renal/hepática ou malignidade disseminada",
          points: 3,
        },
        { label: "Diagnóstico endoscópico", value: "Malignidade do trato GI alto", points: 2 },
        {
          label: "Estigmas de sangramento recente",
          value:
            "Sangue no TGI alto, coágulo aderido, vaso visível ou vaso com sangramento em jato",
          points: 2,
        },
      ],
      interpretation: {
        severity: "high",
        summary: "Rockall completo 11/11: alto risco (≥8).",
        recommendationLevel: "recommend",
        recommendations: [
          "Risco prognóstico alto; alinhe monitorização e tratamento ao quadro clínico e ao protocolo local.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O Rockall completo estima prognóstico após endoscopia; não define sozinho alta, momento da endoscopia ou terapia hemostática.",
          },
        ],
      },
    },
  },
];
