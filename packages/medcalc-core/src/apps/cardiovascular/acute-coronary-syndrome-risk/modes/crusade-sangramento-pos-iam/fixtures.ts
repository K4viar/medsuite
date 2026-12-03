import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { CrusadeInput, CrusadeResult } from "./schema";

export const highBleedingRiskInput: CrusadeInput = {
  hematocritPercent: 28,
  creatinineClearanceMlMin: 25,
  heartRateBpm: 115,
  sex: "female",
  hasChfSignsAtPresentation: true,
  hasPriorVascularDisease: false,
  hasDiabetes: false,
  systolicBpMmHg: 100,
};

export const fixtures: ClinicalFixture<CrusadeInput, CrusadeResult>[] = [
  {
    id: "very-high-crusade",
    label: "NSTEMI com alto risco hemorrágico basal",
    input: highBleedingRiskInput,
    expected: {
      title: "CRUSADE",
      value: 77,
      unit: "pontos",
      tone: "danger",
      score: 77,
      riskBand: "very-high",
      majorBleedingRiskPercent: 19.5,
      metrics: [{ label: "Sangramento maior intra-hospitalar", value: 19.5, unit: "%" }],
      breakdown: [
        { label: "Hematócrito basal", value: 28, unit: "%", points: 9 },
        { label: "Clearance de creatinina", value: 25, unit: "mL/min", points: 35 },
        { label: "Frequência cardíaca", value: 115, unit: "bpm", points: 10 },
        { label: "Sexo feminino", value: "sim", points: 8 },
        { label: "Sinais de IC na apresentação", value: "sim", points: 7 },
        { label: "Doença vascular prévia", value: "não", points: 0 },
        { label: "Diabetes mellitus", value: "não", points: 0 },
        { label: "Pressão sistólica", value: 100, unit: "mmHg", points: 8 },
      ],
      interpretation: {
        severity: "critical",
        summary: "CRUSADE 77: risco muito alto de sangramento maior intra-hospitalar (~19.5%).",
        recommendationLevel: "recommend",
        recommendations: [
          "Use na apresentação de IAM sem supra para reconhecer risco hemorrágico basal, corrigir fatores modificáveis e revisar doses renais, sem retirar terapia antitrombótica indicada apenas pelo escore.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O escore foi derivado em NSTEMI e depende de clearance de creatinina estimado de forma clinicamente adequada.",
          },
          {
            level: "info",
            message:
              "A Diretriz SBC 2021 reproduz o CRUSADE para sangramento maior intrahospitalar. A ESC 2023 prioriza ARC-HBR para alto risco hemorrágico e usa PRECISE-DAPT no planejamento da duração da dupla antiagregação; esses instrumentos não são intercambiáveis.",
          },
          {
            level: "caution",
            message:
              "O CRUSADE não inclui história prévia de sangramento ou diátese hemorrágica e excluiu pacientes em uso de varfarina na derivação. Integre fatores não representados, acesso vascular e tratamento contemporâneo.",
          },
        ],
      },
    },
  },
];
