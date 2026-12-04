import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { AcidBaseElectrolytesInput, AcidBaseElectrolytesResult } from "./schema";

export const fixtures: ClinicalFixture<AcidBaseElectrolytesInput, AcidBaseElectrolytesResult>[] = [
  {
    id: "serumOsmolality-reference",
    label: "Osmolalidade sérica",
    input: {
      mode: "serumOsmolality",
      sodium: 140,
      glucose: 90,
      bun: 14,
    },
    expected: {
      mode: "serumOsmolality",
      calculation: {
        label: "Osmolalidade sérica",
        value: 290,
        unit: "mOsm/kg",
      },
      rawValue: 290,
      crisis: null,
      title: "Osmolalidade sérica",
      value: 290,
      unit: "mOsm/kg",
      tone: "info",
      interpretation: {
        severity: "none",
        summary: "Osmolalidade sérica: 290 mOsm/kg.",
        recommendationLevel: "none",
        recommendations: ["Interpretar o resultado com o exame clínico e a tendência temporal."],
        warnings: [
          {
            level: "caution",
            message:
              "Use as unidades indicadas e interprete o resultado no contexto clínico e na tendência temporal.",
          },
        ],
      },
    },
  },
  {
    id: "anionGap-reference",
    label: "Ânion gap",
    input: {
      mode: "anionGap",
      sodium: 140,
      chloride: 104,
      bicarbonate: 12,
    },
    expected: {
      mode: "anionGap",
      calculation: {
        label: "Ânion gap",
        value: 24,
        unit: "mEq/L",
      },
      rawValue: 24,
      crisis: null,
      title: "Ânion gap",
      value: 24,
      unit: "mEq/L",
      tone: "warning",
      interpretation: {
        severity: "moderate",
        summary: "Ânion gap: 24 mEq/L.",
        recommendationLevel: "consider",
        recommendations: ["Ânion gap elevado: 24 mEq/L."],
        warnings: [
          {
            level: "caution",
            message:
              "Use as unidades indicadas e interprete o resultado no contexto clínico e na tendência temporal.",
          },
          {
            level: "info",
            message:
              "O limite de ânion gap >12 mEq/L pressupõe cálculo sem potássio e deve ser confrontado com o intervalo e o método do laboratório local.",
          },
        ],
      },
    },
  },
  {
    id: "dka-reference",
    label: "CAD com três domínios presentes",
    input: {
      mode: "dka",
      isAdult: true,
      glucose: 250,
      betaHydroxybutyrate: 3,
      bicarbonate: 17,
    },
    expected: {
      mode: "dka",
      calculation: null,
      rawValue: null,
      crisis: {
        status: "criteria-met",
        missing: [],
        criteria: {
          hyperglycemiaOrDiabetes: true,
          ketosis: true,
          acidosis: true,
        },
      },
      title: "CAD — consenso internacional 2024",
      value: "Critérios preenchidos",
      tone: "danger",
      breakdown: [
        {
          label: "Hiperglicemia ou diabetes conhecido",
          value: "Presente",
        },
        {
          label: "Cetose",
          value: "Presente",
        },
        {
          label: "Acidose",
          value: "Presente",
        },
      ],
      interpretation: {
        severity: "critical",
        summary: "CAD — consenso internacional 2024: critérios preenchidos.",
        recommendationLevel: "urgent",
        recommendations: [
          "Critérios laboratoriais de CAD do consenso internacional de 2024 preenchidos; avaliação e tratamento urgentes são necessários.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Use as unidades indicadas e interprete o resultado no contexto clínico e na tendência temporal.",
          },
          {
            level: "caution",
            message:
              "Divergência de diretrizes: esta avaliação implementa, sem mistura, o consenso internacional de 2024. A SBD disponível em 2025 usa para CAD glicose >200 mg/dL e bicarbonato <15 mEq/L, e para EHH glicose >600 mg/dL, osmolalidade efetiva >320 mOsm/kg, pH >7,30 e bicarbonato >15 mmol/L. No Brasil, priorize a SBD e o protocolo local.",
          },
        ],
      },
    },
  },
];
