import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { PediatricMgKgHourInfusionInput, PediatricMgKgHourInfusionResult } from "./schema";

export const fixtures: ClinicalFixture<
  PediatricMgKgHourInfusionInput,
  PediatricMgKgHourInfusionResult
>[] = [
  {
    id: "dose-to-rate",
    label: "Dose pediátrica em mg/kg/h para mL/h",
    input: {
      mode: "dose-to-rate",
      weightKg: 10,
      drugAmountMg: 100,
      finalVolumeMl: 50,
      doseMgKgHour: 0.2,
      rateMlHour: 0,
    },
    expected: {
      title: "Velocidade da infusão",
      value: "1",
      unit: "mL/h",
      tone: "info",
      concentrationMgMl: 2,
      doseMgKgHour: 0.2,
      rateMlHour: 1,
      metrics: [
        { label: "Concentração", value: "2", unit: "mg/mL" },
        { label: "Dose", value: "0.2", unit: "mg/kg/h" },
        { label: "Velocidade", value: "1", unit: "mL/h" },
      ],
      interpretation: {
        severity: "none",
        summary: "Concentração 2 mg/mL; dose 0.2 mg/kg/h; velocidade 1 mL/h.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Confirme peso de dosagem, concentração final, dose máxima, dose cumulativa e biblioteca da bomba antes de administrar.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Conversão dimensional para infusão pediátrica; não valida indicação, dose terapêutica, titulação, estabilidade ou protocolo institucional.",
          },
        ],
      },
    },
  },
];
