import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { ParklandInput, ParklandResult } from "./schema";

export const fixtures: ClinicalFixture<ParklandInput, ParklandResult>[] = [
  {
    id: "aba-adult-20-percent-two-hours",
    label: "ABA 2024, 70 kg, 20% SCQ, 2 horas",
    input: {
      protocol: "aba-2024-2",
      ageYears: 40,
      hasRenalOrHeartFailure: false,
      weightKg: 70,
      tbsaPercent: 20,
      hoursSinceBurn: 2,
      fluidAlreadyGivenMl: 0,
    },
    expected: {
      title: "Reposição inicial — ABA 2024 2 mL",
      value: 2800,
      unit: "mL",
      tone: "warning",
      protocol: "aba-2024-2",
      coefficientMlKgPercent: 2,
      totalFirst24hMl: 2800,
      first8hMl: 1400,
      next16hMl: 1400,
      suggestedCurrentRateMlH: 233.3,
      metrics: [
        { label: "Protocolo selecionado", value: "ABA 2024 2 mL" },
        { label: "Coeficiente inicial", value: 2, unit: "mL/kg/%SCQ" },
        { label: "Primeiras 8 h desde a queimadura", value: 1400, unit: "mL" },
        { label: "16 h seguintes", value: 1400, unit: "mL" },
        { label: "Cristaloide já administrado", value: 0, unit: "mL" },
        { label: "Taxa estimada agora", value: 233.3, unit: "mL/h" },
      ],
      interpretation: {
        severity: "low",
        summary:
          "ABA 2024 2 mL: volume inicial estimado de 2800 mL em 24 h; paciente na fase das primeiras 8 horas.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Titule reposição por diurese, perfusão, lactato/base deficit e protocolo de queimados; a fórmula só estima o início.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A ABA 2024 recomenda iniciar com 2 mL/kg/%SCQ apenas em adultos com queimaduras >=20% SCQ; essa escolha não é a fórmula clássica de Parkland de 4 mL.",
          },
          {
            level: "caution",
            message:
              "Tempo deve ser contado desde a queimadura, não desde a chegada. Atrasos mudam a taxa horária necessária.",
          },
          {
            level: "danger",
            message:
              "A taxa exibida é apenas o restante aritmético da fase após descontar o volume informado; não faça reposição acelerada automática sem reavaliar perfusão e protocolo de queimados.",
          },
        ],
      },
    },
  },
];
