import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { GcspInput, GcspResult } from "./schema";

export const fixtures: ClinicalFixture<GcspInput, GcspResult>[] = [
  {
    id: "severe-two-unreactive-pupils",
    label: "GCS 8 com duas pupilas não reagentes",
    input: { adultTraumaticBrainInjury: true, eye: 2, verbal: 2, motor: 4, unreactivePupils: 2 },
    expected: {
      title: "GCS-P",
      value: 6,
      unit: "pontos",
      tone: "info",
      gcsScore: 8,
      pupilReactivityScore: 2,
      gcspScore: 6,
      isComplete: true,
      notation: "GCS 8: E2 V2 M4; PRS 2; GCS-P 6",
      metrics: [
        { label: "GCS clássico", value: 8, unit: "pontos" },
        { label: "PRS", value: 2, unit: "pontos subtraídos" },
      ],
      breakdown: [
        { label: "Abertura ocular", value: 2, points: 2 },
        { label: "Resposta verbal", value: 2, points: 2 },
        { label: "Resposta motora", value: 4, points: 4 },
        { label: "Pupilas não reagentes", value: 2, points: -2 },
      ],
      interpretation: {
        severity: "none",
        summary: "GCS 8 - PRS 2 = GCS-P 6.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use o GCS-P como índice prognóstico em TCE, preservando GCS e resposta pupilar separadamente na avaliação seriada.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Derivado como índice prognóstico em adultos com TCE. Não há faixas terapêuticas implementadas; preserve GCS e pupilas separadamente e não use o índice isolado para limitar tratamento.",
          },
        ],
      },
    },
  },
  {
    id: "verbal-not-testable",
    label: "Componente verbal não testável",
    input: {
      adultTraumaticBrainInjury: true,
      eye: 4,
      verbal: "not-testable",
      motor: 6,
      unreactivePupils: 0,
    },
    expected: {
      title: "GCS-P",
      value: "NT",
      tone: "warning",
      gcsScore: null,
      pupilReactivityScore: 0,
      gcspScore: null,
      isComplete: false,
      notation: "E4 VNT M6; PRS 0; GCS-P NT",
      metrics: [
        { label: "GCS clássico", value: "NT" },
        { label: "PRS", value: 0, unit: "pontos" },
      ],
      breakdown: [
        { label: "Abertura ocular", value: 4, points: 4 },
        { label: "Resposta verbal", value: "NT" },
        { label: "Resposta motora", value: 6, points: 6 },
        { label: "Pupilas não reagentes", value: 0, points: 0 },
      ],
      interpretation: {
        severity: "none",
        summary: "E4 VNT M6; PRS 0: GCS-P não calculado.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Registre os componentes GCS disponíveis e o PRS separadamente; documente cada fator que tornou o exame NT.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O GCS-P exige total GCS e reatividade pupilar válidos. Não impute 1 ou 0 a componente/pupila NT para produzir o índice.",
          },
        ],
      },
    },
  },
];
