import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { PediatricGcsInput, PediatricGcsResult } from "./schema";

export const fixtures: ClinicalFixture<PediatricGcsInput, PediatricGcsResult>[] = [
  {
    id: "preverbal-moderate",
    label: "Criança pré-verbal com total completo",
    input: { ageMonths: 18, eye: 2, verbal: 3, motor: 4 },
    expected: {
      title: "Glasgow Pediátrica",
      value: 9,
      unit: "pontos",
      tone: "warning",
      score: 9,
      severityBand: "moderate",
      isComplete: true,
      notation: "GCS 9: E2 V3 M4",
      breakdown: [
        { label: "Idade", value: 18, unit: "meses" },
        { label: "Descritores aplicados", value: "Lactente (< 24 meses)" },
        { label: "Abertura ocular", value: 2, points: 2 },
        { label: "Resposta verbal pediátrica", value: 3, points: 3 },
        { label: "Resposta motora pediátrica", value: 4, points: 4 },
      ],
      interpretation: {
        severity: "moderate",
        summary: "GCS pediátrico 9/15 (E2 V3 M4); em TCE, faixa moderada (9–13).",
        recommendationLevel: "urgent",
        recommendations: [
          "Em TCE, esta faixa exige avaliação e reavaliação conforme protocolo pediátrico local, sem usar o total isoladamente.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Neste modo, o protocolo pediátrico brasileiro HINSG/SESA-ES (2026) classifica TCE como leve em 14–15, moderado em 9–13 e grave em 3–8; o NICE NG232 usa 13–15, 9–12 e 3–8. A faixa brasileira foi aplicada aqui; nenhuma delas substitui E/V/M ou deve ser extrapolada para causas não traumáticas.",
          },
        ],
      },
    },
  },
  {
    id: "verbal-component-not-testable",
    label: "Componente verbal pediátrico não testável",
    input: { ageMonths: 36, eye: 4, verbal: "not-testable", motor: 6 },
    expected: {
      title: "Glasgow Pediátrica",
      value: "NT",
      tone: "warning",
      score: null,
      severityBand: null,
      isComplete: false,
      notation: "E4 VNT M6",
      breakdown: [
        { label: "Idade", value: 36, unit: "meses" },
        { label: "Descritores aplicados", value: "Criança (24–59 meses)" },
        { label: "Abertura ocular", value: 4, points: 4 },
        { label: "Resposta verbal pediátrica", value: "NT" },
        { label: "Resposta motora pediátrica", value: 6, points: 6 },
      ],
      interpretation: {
        severity: "none",
        summary: "E4 VNT M6: total não calculado porque há componente não testável.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Registre os três componentes separadamente e documente o motivo de cada componente não testável.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Intubação é VNT. Não converta NT em 1 ou 0 e não informe total quando qualquer componente não puder ser testado.",
          },
        ],
      },
    },
  },
];
