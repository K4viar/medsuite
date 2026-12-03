import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { NeonatalBilirubinInput, NeonatalBilirubinResult } from "./schema";

export const fixtures: ClinicalFixture<NeonatalBilirubinInput, NeonatalBilirubinResult>[] = [
  {
    id: "neonatal-bilirubin-aap-above-photo",
    label: "AAP above phototherapy",
    description:
      "Tabela suplementar 1 da AAP. Aos 36 h e 35 semanas, 14,2 mg/dL ultrapassa o limiar de 12,5 mg/dL.",
    input: {
      protocol: "aap",
      ga: 35,
      ageHours: 36,
      bilirubinTotal: 14.2,
      measureType: "bst",
      risk: "noRisk",
      isUnderPhototherapy: false,
    },
    expected: {
      protocol: "aap",
      bhutaniThresholds: null,
      urgency: "phototherapy",
      zone: null,
      primaryDeltaLabel: "1.7 mg/dL acima",
      secondaryDeltaLabel: "5.2 mg/dL abaixo",
      activePhototherapyThreshold: 12.5,
      activeEscalationThreshold: 17.4,
      activeExchangeThreshold: 19.4,
      gaBucket: null,
      riskAdjustmentNote: null,
      suspensionThreshold: null,
      suspensionStatus: null,
      latestMeasurement: {
        id: "latest",
        ageHours: 36,
        value: 14.2,
        unit: "mg/dL",
        type: "bst",
      },
      interpretation: {
        severity: "high",
        summary: "AAP 2022: fototerapia indicada aos 36h de vida.",
        recommendationLevel: "recommend",
        recommendations: [
          "AAP 2022: limiar terapêutico atingido. Iniciar ou intensificar fototerapia conforme o protocolo aplicável.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Integrar o resultado ao exame clínico, idade gestacional, idade em horas e fatores de risco do recém-nascido.",
          },
        ],
      },
    },
  },
  {
    id: "neonatal-bilirubin-bhutani-high",
    label: "Bhutani high zone",
    description: "Bhutani na zona de alto risco.",
    input: {
      protocol: "bhutani",
      ga: 38,
      birthWeightGrams: 3200,
      cohortConfirmed: true,
      ageHours: 36,
      bilirubinTotal: 14,
      measureType: "bst",
      risk: "noRisk",
      isUnderPhototherapy: false,
    },
    expected: {
      protocol: "bhutani",
      bhutaniThresholds: null,
      urgency: null,
      zone: "high",
      primaryDeltaLabel: "Acima do P95",
      secondaryDeltaLabel: null,
      activePhototherapyThreshold: null,
      activeEscalationThreshold: null,
      activeExchangeThreshold: null,
      gaBucket: null,
      riskAdjustmentNote: null,
      suspensionThreshold: null,
      suspensionStatus: null,
      latestMeasurement: {
        id: "latest",
        ageHours: 36,
        value: 14,
        unit: "mg/dL",
        type: "bst",
      },
      interpretation: {
        severity: "high",
        summary: "Bhutani: Zona de Alto Risco aos 36h de vida (leitura gráfica aproximada).",
        recommendationLevel: "recommend",
        recommendations: [
          "Zona de alto risco no nomograma de Bhutani. Reavaliar imediatamente e checar a curva terapêutica correspondente.",
          "Se houver perspectiva de alta, preferir observação prolongada ou repetição de bilirrubina em curto intervalo.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O nomograma de Bhutani estratifica risco de hiperbilirrubinemia, mas não substitui os limiares terapêuticos AAP/SBP.",
          },
          {
            level: "caution",
            message:
              "Coorte de Bhutani: recém-nascidos clinicamente bem com ≥36 semanas e peso ao nascer ≥2.000 g ou com ≥35 semanas e peso ≥2.500 g. Use a primeira BST pré-alta entre 18 e 72 horas, em RN adequado para a idade gestacional, Coombs direto sem positividade conhecida e sem fototerapia prévia.",
          },
          {
            level: "info",
            message:
              "Correlacione o resultado com idade pós-natal, exame clínico, fatores de risco e plano de alta do recém-nascido.",
          },
        ],
      },
    },
  },
  {
    id: "neonatal-bilirubin-sbp-risk-adjusted",
    label: "SBP with risk factor",
    description: "SBP com ajuste de risco em RN termo.",
    input: {
      protocol: "sbp",
      ga: 39,
      ageHours: 36,
      bilirubinTotal: 10,
      measureType: "bst",
      risk: "risk",
      isUnderPhototherapy: false,
    },
    expected: {
      protocol: "sbp",
      bhutaniThresholds: null,
      urgency: "phototherapy",
      zone: null,
      primaryDeltaLabel: "0.5 mg/dL acima",
      secondaryDeltaLabel: "10.0 mg/dL abaixo",
      activePhototherapyThreshold: 9.5,
      activeEscalationThreshold: null,
      activeExchangeThreshold: 20,
      gaBucket: "38_plus",
      riskAdjustmentNote:
        "RN ≥35 semanas com fatores agravantes: reduzir o limiar de fototerapia em 2 mg/dL.",
      suspensionThreshold: null,
      suspensionStatus: "not-applicable",
      latestMeasurement: {
        id: "latest",
        ageHours: 36,
        value: 10,
        unit: "mg/dL",
        type: "bst",
      },
      interpretation: {
        severity: "high",
        summary: "SBP: limiar de fototerapia atingido aos 36h de vida.",
        recommendationLevel: "recommend",
        recommendations: [
          "SBP: limiar terapêutico atingido. Iniciar ou intensificar fototerapia conforme o protocolo aplicável.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "RN ≥35 semanas com fatores agravantes: reduzir o limiar de fototerapia em 2 mg/dL.",
          },
          {
            level: "caution",
            message:
              "Integrar o resultado ao exame clínico, idade gestacional, idade em horas e fatores de risco do recém-nascido.",
          },
        ],
      },
    },
  },
];
