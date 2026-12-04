import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { DropsConversionInput, DropsConversionResult } from "./schema";

export const fixtures: ClinicalFixture<DropsConversionInput, DropsConversionResult>[] = [
  {
    id: "macrodrip-20-gtt-to-rate",
    label: "20 gotas/min em equipo 20 gotas/mL para mL/h",
    input: { mode: "drops-to-rate", dropsPerMinute: 20, mlPerHour: 0, dropFactorGttPerMl: 20 },
    expected: {
      title: "Velocidade de infusão",
      value: "60",
      unit: "mL/h",
      tone: "info",
      dropsPerMinute: 20,
      mlPerHour: 60,
      mlPerMinute: 1,
      metrics: [
        { label: "Gotejamento", value: "20", unit: "gotas/min" },
        { label: "Velocidade", value: "60", unit: "mL/h" },
        { label: "Volume por minuto", value: "1", unit: "mL/min" },
        { label: "Fator do equipo", value: 20, unit: "gotas/mL" },
      ],
      interpretation: {
        severity: "none",
        summary: "20 gotas/min com equipo de 20 gotas/mL equivale a 60 mL/h.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Confirme o fator de gotas no equipo usado à beira-leito antes de ajustar a bomba ou equipo gravitacional.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A conversão é dimensional; confirme o fator impresso no equipo, a prescrição, a concentração e os limites de segurança antes de administrar.",
          },
        ],
      },
    },
  },
  {
    id: "macrodrip-20-rate-to-gtt",
    label: "60 mL/h em equipo 20 gotas/mL para gotas/min",
    input: { mode: "rate-to-drops", dropsPerMinute: 0, mlPerHour: 60, dropFactorGttPerMl: 20 },
    expected: {
      title: "Gotejamento",
      value: "20",
      unit: "gotas/min",
      tone: "info",
      dropsPerMinute: 20,
      mlPerHour: 60,
      mlPerMinute: 1,
      metrics: [
        { label: "Gotejamento", value: "20", unit: "gotas/min" },
        { label: "Velocidade", value: "60", unit: "mL/h" },
        { label: "Volume por minuto", value: "1", unit: "mL/min" },
        { label: "Fator do equipo", value: 20, unit: "gotas/mL" },
      ],
      interpretation: {
        severity: "none",
        summary: "60 mL/h com equipo de 20 gotas/mL equivale a 20 gotas/min.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Confirme o fator de gotas no equipo usado à beira-leito antes de ajustar a bomba ou equipo gravitacional.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A conversão é dimensional; confirme o fator impresso no equipo, a prescrição, a concentração e os limites de segurança antes de administrar.",
          },
        ],
      },
    },
  },
];
