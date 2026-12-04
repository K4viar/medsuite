import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { DkaSeverityInput, DkaSeverityResult } from "./schema";

export const fixtures: ClinicalFixture<DkaSeverityInput, DkaSeverityResult>[] = [
  {
    id: "severe-dka",
    label: "DKA grave",
    input: {
      isAdult: true,
      hasKnownDiabetes: true,
      glucoseMgDl: 180,
      betaHydroxybutyrateMmolL: 7.2,
      venousPh: 6.98,
      bicarbonateMmolL: 8,
      mentalStatus: "stupor-coma",
    },
    expected: {
      title: "Gravidade da DKA",
      value: "grave",
      tone: "danger",
      severityIndex: 3,
      classification: "severe",
      metrics: [
        { label: "Critérios diagnósticos D/K/A", value: "atendidos" },
        { label: "Nível de cuidado sugerido", value: "UTI" },
      ],
      breakdown: [
        { label: "β-hidroxibutirato", value: 7.2, unit: "mmol/L", points: 3 },
        { label: "pH venoso", value: 6.98, points: 3 },
        { label: "Bicarbonato", value: 8, unit: "mmol/L", points: 3 },
        { label: "Estado mental", value: "Estupor/coma", points: 3 },
      ],
      interpretation: {
        severity: "critical",
        summary:
          "Cetoacidose diabética grave pelo pior marcador informado, após confirmação dos critérios D/K/A.",
        recommendationLevel: "urgent",
        recommendations: [
          "Critérios de CAD preenchidos: providencie avaliação e tratamento urgentes conforme protocolo adulto e monitorização seriada.",
          "Use junto com anion gap, potássio, osmolalidade, volemia, gatilho da DKA e protocolo institucional.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Esta via implementa a classificação inicial do consenso internacional de 2024 para adultos; os cortes não são validados para cetoacidose diabética pediátrica.",
          },
          {
            level: "caution",
            message:
              "O capítulo de CAD da SBD, revisado em março de 2023, usa glicose >200 mg/dL, pH venoso <7,30 e/ou bicarbonato <15 mEq/L para o diagnóstico e baseia a gravidade principalmente no pH venoso. No Brasil, confronte este resultado com a SBD e o protocolo local.",
          },
          {
            level: "caution",
            message:
              "Glicemia normal não exclui CAD em pessoa com diabetes conhecido (por exemplo, durante gestação, jejum, doença aguda ou uso de inibidor de SGLT2); confirme cetonemia e acidose e siga o protocolo específico.",
          },
          {
            level: "caution",
            message:
              "A classificação resume gravidade inicial; deterioração neurológica, choque, hipocalemia ou comorbidades podem exigir cuidado superior.",
          },
        ],
      },
    },
  },
];
