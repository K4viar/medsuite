import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { BishopScoreInput, BishopScoreResult } from "./schema";

const LIMITATION_MESSAGE =
  "O Bishop Score apoia a avaliação cervical pré-indução, mas deve ser integrado à indicação obstétrica, paridade, vitalidade fetal e protocolo institucional.";

export const fixtures: ClinicalFixture<BishopScoreInput, BishopScoreResult>[] = [
  {
    id: "bishop-unfavorable",
    label: "Colo desfavorável",
    description: "Paciente com critérios cervicais desfavoráveis.",
    input: {
      dilationCm: 1,
      effacementPercent: 30,
      station: -3,
      consistency: "firm",
      position: "posterior",
    },
    expected: {
      totalScore: 1,
      components: {
        dilation: 1,
        effacement: 0,
        station: 0,
        consistency: 0,
        position: 0,
      },
      interpretation: {
        severity: "moderate",
        summary: "≤6: colo desfavorável",
        recommendationLevel: "consider",
        recommendations: [
          "Colo desfavorável; considerar maturação cervical conforme protocolo local e contexto materno-fetal.",
        ],
        warnings: [{ level: "info", message: LIMITATION_MESSAGE }],
      },
    },
  },
  {
    id: "bishop-intermediate",
    label: "Zona intermediária",
    description: "Paciente com Bishop intermediário.",
    input: {
      dilationCm: 1,
      effacementPercent: 60,
      station: -1,
      consistency: "soft",
      position: "posterior",
    },
    expected: {
      totalScore: 7,
      components: {
        dilation: 1,
        effacement: 2,
        station: 2,
        consistency: 2,
        position: 0,
      },
      interpretation: {
        severity: "low",
        summary: "7: acima do corte de 6 para a escolha do método",
        recommendationLevel: "consider",
        recommendations: [
          "O escore 7 está acima do corte de 6 usado pelo NICE para escolher o método. Integre o exame à indicação obstétrica e ao protocolo do serviço.",
        ],
        warnings: [{ level: "info", message: LIMITATION_MESSAGE }],
      },
    },
  },
  {
    id: "bishop-favorable",
    label: "Colo favorável",
    description: "Paciente com achados favoráveis para indução.",
    input: {
      dilationCm: 5,
      effacementPercent: 80,
      station: 1,
      consistency: "soft",
      position: "anterior",
    },
    expected: {
      totalScore: 13,
      components: {
        dilation: 3,
        effacement: 3,
        station: 3,
        consistency: 2,
        position: 2,
      },
      interpretation: {
        severity: "none",
        summary: "≥8: colo favorável",
        recommendationLevel: "none",
        recommendations: [
          "Colo favorável; há maior probabilidade de indução bem-sucedida, sem substituir o protocolo institucional.",
        ],
        warnings: [{ level: "info", message: LIMITATION_MESSAGE }],
      },
    },
  },
];
