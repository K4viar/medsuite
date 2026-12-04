import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { SapsIiInput, SapsIiResult } from "./schema";

export const fixtures: ClinicalFixture<SapsIiInput, SapsIiResult>[] = [
  {
    id: "high-severity-icu",
    label: "Paciente grave nas primeiras 24 h de UTI",
    input: {
      ageYears: 72,
      heartRateBpm: 130,
      systolicBpMmHg: 80,
      temperatureC: 39.2,
      isMechanicallyVentilated: true,
      pao2Fio2Ratio: 150,
      bloodUreaNitrogenMgDl: 40,
      urineOutputMlDay: 600,
      sodiumMEqL: 150,
      potassiumMEqL: 5.5,
      bicarbonateMEqL: 18,
      bilirubinMgDl: 5,
      whiteBloodCell10e3PerUl: 22,
      glasgowComaScale: 10,
      chronicDisease: "metastatic-cancer",
      admissionType: "medical",
    },
    expected: {
      title: "SAPS II",
      value: 82,
      unit: "pontos",
      tone: "neutral",
      score: 82,
      mortalityPercent: 93.6,
      metrics: [{ label: "Probabilidade do modelo original (1993)", value: 93.6, unit: "%" }],
      breakdown: [
        { label: "Idade", value: 72, unit: "anos", points: 15 },
        { label: "Frequência cardíaca", value: 130, unit: "bpm", points: 4 },
        { label: "Pressão sistólica", value: 80, unit: "mmHg", points: 5 },
        { label: "Temperatura >=39 °C", value: "sim", points: 3 },
        { label: "PaO2/FiO2", value: 150, points: 9 },
        { label: "Ureia nitrogenada", value: 40, unit: "mg/dL", points: 6 },
        { label: "Diurese em 24 h", value: 600, unit: "mL", points: 4 },
        { label: "Sódio", value: 150, unit: "mEq/L", points: 1 },
        { label: "Potássio", value: 5.5, unit: "mEq/L", points: 3 },
        { label: "Bicarbonato", value: 18, unit: "mEq/L", points: 3 },
        { label: "Bilirrubina", value: 5, unit: "mg/dL", points: 4 },
        { label: "Leucócitos", value: 22, unit: "10^3/uL", points: 3 },
        { label: "Glasgow", value: 10, points: 7 },
        { label: "Doença crônica", value: "Câncer metastático", points: 9 },
        { label: "Tipo de admissão", value: "Clínica", points: 6 },
      ],
      interpretation: {
        severity: "none",
        summary: "SAPS II 82; probabilidade de mortalidade hospitalar pelo modelo original: 93.6%.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use para estratificação prognóstica de coortes de UTI, auditoria e comunicação de gravidade, não como decisão terapêutica isolada.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Use o pior valor de cada variável nas primeiras 24 horas de UTI e o Glasgow confiável anterior à sedação ou paralisia.",
          },
          {
            level: "info",
            message:
              "O estudo original excluiu menores de 18 anos, queimados, unidade coronariana e cirurgia cardíaca; valide a aplicabilidade antes de usar para prognóstico individual.",
          },
          {
            level: "caution",
            message:
              "A equação de 1993 não é uma categoria individual de risco e pode estar descalibrada em UTIs atuais. Evidência nacional francesa de 2015-2025 encontrou superestimação sistemática; use calibração local para benchmarking.",
          },
          {
            level: "info",
            message:
              "No Brasil, a RDC Anvisa 7/2010 exige um sistema prognóstico sustentado pela literatura, sem impor SAPS II. Documentos assistenciais atuais podem adotar SAPS 3; siga o padrão institucional e não misture os modelos.",
          },
        ],
      },
    },
  },
];
