import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { GcsInput, GcsResult } from "./schema";

export const fixtures: ClinicalFixture<GcsInput, GcsResult>[] = [
  {
    id: "gcs-15",
    label: "GCS 15",
    description: "Paciente plenamente responsivo.",
    input: { eye: 4, verbal: 5, motor: 6 },
    expected: {
      totalScore: 15,
      isComplete: true,
      components: {
        eye: { score: 4, label: "Espontânea", testable: true, notation: "E4" },
        verbal: { score: 5, label: "Orientado", testable: true, notation: "V5" },
        motor: { score: 6, label: "Obedece comandos", testable: true, notation: "M6" },
      },
      notation: "GCS 15: E4 V5 M6",
      interpretation: {
        severity: "low",
        summary: "15/15: em TCE, faixa leve (13–15).",
        recommendationLevel: "none",
        recommendations: [
          "Mantenha documentação seriada. GCS 15 não exclui déficit focal ou TCE; GCS abaixo do basal exige contextualização.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Registre sempre E/V/M e fatores de interferência; o total isolado perde informação clínica.",
          },
          {
            level: "info",
            message:
              "As faixas 13–15, 9–12 e 3–8 classificam a gravidade do TCE; não identificam a causa do rebaixamento nem determinam conduta isoladamente.",
          },
        ],
      },
    },
  },
  {
    id: "gcs-8",
    label: "GCS 8",
    description: "Paciente com rebaixamento grave.",
    input: { eye: 2, verbal: 2, motor: 4 },
    expected: {
      totalScore: 8,
      isComplete: true,
      components: {
        eye: { score: 2, label: "À pressão", testable: true, notation: "E2" },
        verbal: { score: 2, label: "Sons incompreensíveis", testable: true, notation: "V2" },
        motor: { score: 4, label: "Flexão normal à pressão", testable: true, notation: "M4" },
      },
      notation: "GCS 8: E2 V2 M4",
      interpretation: {
        severity: "high",
        summary: "8/15: em TCE, faixa grave (3–8).",
        recommendationLevel: "urgent",
        recommendations: [
          "Em TCE, esta faixa requer resposta urgente conforme o protocolo local; integre componentes, tendência, pupilas, via aérea e fatores confundidores.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Registre sempre E/V/M e fatores de interferência; o total isolado perde informação clínica.",
          },
          {
            level: "info",
            message:
              "As faixas 13–15, 9–12 e 3–8 classificam a gravidade do TCE; não identificam a causa do rebaixamento nem determinam conduta isoladamente.",
          },
        ],
      },
    },
  },
  {
    id: "gcs-intubated",
    label: "GCS incompleto por intubação",
    description: "Paciente intubado com componente verbal não testável.",
    input: { eye: 4, verbal: "intubated", motor: 6 },
    expected: {
      totalScore: null,
      isComplete: false,
      components: {
        eye: { score: 4, label: "Espontânea", testable: true, notation: "E4" },
        verbal: {
          score: null,
          label: "Não testável (intubado)",
          testable: false,
          notation: "VNT (intubado)",
        },
        motor: { score: 6, label: "Obedece comandos", testable: true, notation: "M6" },
      },
      notation: "E4 VNT (intubado) M6",
      interpretation: {
        severity: "none",
        summary: "Escore total não calculado (há componente NT).",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Comunique os componentes testáveis e o motivo de NT; não estime nem substitua o componente ausente por 1.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A orientação oficial do GCS é não informar total quando qualquer componente for não testável, inclusive por intubação, sedação, paralisia ou trauma local.",
          },
        ],
      },
    },
  },
];
