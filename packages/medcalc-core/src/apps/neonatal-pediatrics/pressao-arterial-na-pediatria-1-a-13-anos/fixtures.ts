import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { PediatricBloodPressureInput, PediatricBloodPressureResult } from "./schema";

export const fixtureInput: PediatricBloodPressureInput = {
  ageYears: 8,
  systolicMmHg: 112,
  diastolicMmHg: 75,
  systolicP90MmHg: 108,
  systolicP95MmHg: 112,
  diastolicP90MmHg: 70,
  diastolicP95MmHg: 74,
};

export const fixtures: ClinicalFixture<
  PediatricBloodPressureInput,
  PediatricBloodPressureResult
>[] = [
  {
    id: "stage-1",
    label: "PA estágio 1 por percentil",
    input: fixtureInput,
    expected: {
      title: "Pressão arterial pediátrica",
      value: "Hipertensão estágio 1",
      tone: "danger",
      category: "stage-1",
      systolicCategory: "stage-1",
      diastolicCategory: "stage-1",
      usesAdolescentThresholds: false,
      metrics: [
        { label: "PAS", value: 112, unit: "mmHg" },
        { label: "PAD", value: 75, unit: "mmHg" },
        { label: "Limiar P95+12 PAS/PAD", value: "124/86", unit: "mmHg" },
      ],
      breakdown: [
        { label: "Classificação sistólica", value: "Hipertensão estágio 1" },
        { label: "Classificação diastólica", value: "Hipertensão estágio 1" },
      ],
      interpretation: {
        severity: "high",
        summary: "PA 112/75 mmHg: Hipertensão estágio 1.",
        recommendationLevel: "recommend",
        recommendations: [
          "Confirme com novas medidas auscultatórias, avalie sintomas/risco e siga o fluxo local para hipertensão estágio 1.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Para 1–12 anos, informe P90/P95 específicos para idade, sexo e altura obtidos da tabela normativa; este módulo classifica, mas não calcula percentil de altura/BP.",
          },
          {
            level: "caution",
            message:
              "Diagnóstico de hipertensão pediátrica requer técnica adequada, manguito correto e confirmação em medidas/visitas apropriadas, salvo urgência clínica.",
          },
        ],
      },
    },
  },
];
