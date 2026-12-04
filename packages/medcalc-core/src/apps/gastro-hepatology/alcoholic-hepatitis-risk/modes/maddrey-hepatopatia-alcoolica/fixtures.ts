import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { MaddreyInput, MaddreyResult } from "./schema";

export const fixtures: ClinicalFixture<MaddreyInput, MaddreyResult>[] = [
  {
    id: "severe-alcoholic-hepatitis",
    label: "Hepatite alcoólica grave",
    input: { patientPtSeconds: 20, controlPtSeconds: 12, bilirubinMgDl: 15 },
    expected: {
      title: "Maddrey DF",
      value: 51.8,
      tone: "danger",
      score: 51.8,
      ptDifferenceSeconds: 8,
      severityBand: "severe",
      metrics: [
        { label: "Classificação", value: "grave pelo mDF (≥ 32)" },
        { label: "Diferença de TP", value: 8, unit: "s" },
      ],
      breakdown: [
        { label: "TP paciente", value: 20, unit: "s" },
        { label: "TP controle", value: 12, unit: "s" },
        { label: "Componente 4,6 × ΔTP", value: 36.8 },
        { label: "Bilirrubina", value: 15, unit: "mg/dL" },
      ],
      interpretation: {
        severity: "high",
        summary: "Função discriminante de Maddrey modificada 51.8: grave pelo mDF (≥ 32).",
        recommendationLevel: "recommend",
        recommendations: [
          "Confirme o diagnóstico, calcule o MELD e avalie infecção, sangramento, lesão renal e demais contraindicações antes de qualquer decisão sobre corticoide.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Use o TP controle do mesmo laboratório e método da amostra do paciente. Diferenças entre controles alteram materialmente o mDF.",
          },
          {
            level: "info",
            message:
              "O mDF não confirma o diagnóstico nem deve decidir corticoide isoladamente; a diretriz ACG 2024 prioriza MELD > 20 para estratificar gravidade e orientar tratamento.",
          },
        ],
      },
    },
  },
];
