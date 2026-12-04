import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { VentricularArrhythmiaRiskInput, VentricularArrhythmiaRiskResult } from "./schema";

export const highRiskTisdaleInput: VentricularArrhythmiaRiskInput = {
  ageYears: 70,
  isInCardiacCareUnit: true,
  qtcIsAdmissionBazett: true,
  hasFullyPacedVentricularRhythm: false,
  sex: "female",
  isTakingLoopDiuretic: true,
  potassiumMeqL: 3.2,
  qtcMs: 470,
  hasAcuteMyocardialInfarction: false,
  hasSepsis: true,
  hasHeartFailure: true,
  qtcProlongingDrugCount: "two-or-more",
};

export const fixtures: ClinicalFixture<
  VentricularArrhythmiaRiskInput,
  VentricularArrhythmiaRiskResult
>[] = [
  {
    id: "high-risk-tisdale",
    label: "Risco alto de QTc prolongado em paciente hospitalizada",
    input: highRiskTisdaleInput,
    expected: {
      title: "Tisdale — prolongamento do QTc",
      value: 19,
      unit: "pontos",
      tone: "danger",
      score: 19,
      riskBand: "high",
      qtcProlongationIncidencePercent: 73,
      metrics: [{ label: "Incidência no grupo de validação", value: 73, unit: "%" }],
      breakdown: [
        { label: "Idade ≥68 anos", value: "sim", points: 1 },
        { label: "Sexo feminino", value: "sim", points: 1 },
        { label: "Diurético de alça", value: "sim", points: 1 },
        { label: "Potássio ≤3,5 mEq/L", value: 3.2, unit: "mEq/L", points: 2 },
        { label: "QTc de admissão ≥450 ms", value: 470, unit: "ms", points: 2 },
        { label: "IAM agudo", value: "não", points: 0 },
        { label: "Sepse", value: "sim", points: 3 },
        { label: "Insuficiência cardíaca", value: "sim", points: 3 },
        { label: "Fármacos que prolongam QTc", value: "2 ou mais", points: 6 },
      ],
      interpretation: {
        severity: "high",
        summary:
          "Tisdale 19: faixa de risco alto; incidência de ~73% no grupo de validação original.",
        recommendationLevel: "recommend",
        recommendations: [
          "Use como apoio à revisão de fármacos, correção eletrolítica e decisão sobre ECG/telemetria na unidade de cuidados cardíacos; o escore não prescreve uma conduta isoladamente.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O desfecho original foi QTc ≥500 ms ou aumento ≥60 ms. O escore não prediz torsades diretamente e não substitui a avaliação de síncope, arritmia ou QT longo congênito.",
          },
          {
            level: "caution",
            message:
              "Calibração limitada: derivação e validação ocorreram em unidades críticas cardíacas de um único hospital, com QTc de admissão por Bazett e sem ritmo ventricular totalmente estimulado.",
          },
          {
            level: "info",
            message:
              "O artigo apresenta uma inconsistência tipográfica na faixa alta: resumo e uso consolidado adotam 11–21 pontos, enquanto a Tabela 6 imprime >11; esta calculadora usa ≥11 pontos.",
          },
        ],
      },
    },
  },
];
