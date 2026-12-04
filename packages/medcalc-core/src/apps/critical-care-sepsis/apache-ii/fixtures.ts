import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { ApacheInput, ApacheResult } from "./schema";

export const fixtures: ClinicalFixture<ApacheInput, ApacheResult>[] = [
  {
    id: "high-severity-icu",
    label: "UTI com fisiologia aguda grave",
    input: {
      temperatureC: 39.2,
      meanArterialPressureMmHg: 65,
      heartRateBpm: 120,
      respiratoryRateBpm: 28,
      fio2Fraction: 0.4,
      pao2MmHg: 58,
      arterialPh: 7.28,
      sodiumMmolL: 128,
      potassiumMmolL: 5.8,
      creatinineMgDl: 2.2,
      hematocritPercent: 32,
      wbc10e3uL: 18,
      gcs: 10,
      ageYears: 68,
      hasAcuteRenalFailure: false,
      hasSevereChronicOrganInsufficiency: true,
      admissionType: "nonoperative-or-emergency-postoperative",
    },
    expected: {
      title: "APACHE-II",
      value: 35,
      unit: "pontos",
      tone: "neutral",
      score: 35,
      acutePhysiologyScore: 25,
      agePoints: 5,
      chronicHealthPoints: 5,
      metrics: [
        { label: "Fisiologia aguda", value: 25, unit: "pontos" },
        { label: "Idade", value: 5, unit: "pontos" },
        { label: "Saúde crônica", value: 5, unit: "pontos" },
      ],
      breakdown: [
        { label: "Temperatura retal", value: "39,2 °C", points: 3 },
        { label: "Pressão arterial média", value: "65 mmHg", points: 2 },
        { label: "Frequência cardíaca", value: "120/min", points: 2 },
        { label: "Frequência respiratória", value: "28/min", points: 1 },
        { label: "PaO2 (FiO2 <0,50)", value: "58 mmHg", points: 3 },
        { label: "pH arterial", value: "7,28", points: 2 },
        { label: "Sódio", value: "128 mmol/L", points: 2 },
        { label: "Potássio", value: "5,8 mmol/L", points: 1 },
        { label: "Creatinina", value: "2,2 mg/dL", points: 3 },
        { label: "Hematócrito", value: "32%", points: 0 },
        { label: "Leucócitos", value: "18 ×10³/µL", points: 1 },
        { label: "Glasgow", value: 10, points: 5 },
      ],
      interpretation: {
        severity: "none",
        summary: "APACHE-II 35 pontos.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use o total para estratificação prognóstica de grupos; não como decisão isolada de tratamento, limitação de suporte ou prognóstico individual.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Use o valor que produz mais pontos em cada domínio nas primeiras 24 horas após a admissão na UTI, temperatura retal e Glasgow confiável anterior à sedação ou paralisia.",
          },
          {
            level: "caution",
            message:
              "O Anexo 2C do Ministério da Saúde imprime FiO2 >=0,50 e <=0,50 no mesmo limiar e PaO2 56-60/<56. Este módulo preserva o instrumento original: gradiente A-a quando FiO2 >=0,50, PaO2 quando FiO2 <0,50 e faixas 55-60/<55 mmHg.",
          },
          {
            level: "caution",
            message:
              "O critério crônico só vale se já existia antes desta internação e atender às definições originais; doença renal crônica conta apenas com diálise crônica.",
          },
          {
            level: "info",
            message:
              "No Brasil, a Conitec recomenda APACHE-II especificamente para prognóstico de adultos com intoxicação por organofosforados em UTI; o Manual do Ministério da Saúde usa SAPS-3 e SOFA como exemplos gerais atuais. A IDSA 2024 sugere APACHE-II na infecção intra-abdominal complicada, de forma condicional e com baixa certeza.",
          },
          {
            level: "info",
            message:
              "O módulo calcula apenas o escore bruto. Não há faixas universais de gravidade ou mortalidade para o total isolado: a estimativa original depende do diagnóstico e a calibração varia entre populações e UTIs.",
          },
        ],
      },
    },
  },
];
