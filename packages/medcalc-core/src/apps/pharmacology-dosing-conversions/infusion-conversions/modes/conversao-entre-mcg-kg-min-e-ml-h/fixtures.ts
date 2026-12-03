import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { InfusionConversionInput, InfusionConversionResult } from "./schema";

export const fixtures: ClinicalFixture<InfusionConversionInput, InfusionConversionResult>[] = [
  {
    id: "dose-to-rate",
    label: "400 mg em 250 mL, 5 mcg/kg/min, 70 kg",
    input: {
      mode: "dose-to-rate",
      weightKg: 70,
      drugAmountMg: 400,
      diluentVolumeMl: 250,
      doseMcgKgMin: 5,
      rateMlH: 0,
    },
    expected: {
      title: "Velocidade da infusão",
      value: "13.13",
      unit: "mL/h",
      tone: "info",
      concentrationMcgMl: 1600,
      doseMcgKgMin: 5,
      rateMlH: 13.125,
      metrics: [
        { label: "Concentração", value: "1600", unit: "mcg/mL" },
        { label: "Dose", value: "5", unit: "mcg/kg/min" },
        { label: "Velocidade", value: "13.13", unit: "mL/h" },
      ],
      interpretation: {
        severity: "none",
        summary: "Concentração 1600 mcg/mL; dose 5 mcg/kg/min; velocidade 13.13 mL/h.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Confirme concentração final, peso de dosagem, dose máxima, compatibilidade e biblioteca da bomba antes de administrar.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Conversão dimensional; não valida dose terapêutica, diluição institucional, titulação ou limites do fármaco.",
          },
        ],
      },
    },
  },
];
