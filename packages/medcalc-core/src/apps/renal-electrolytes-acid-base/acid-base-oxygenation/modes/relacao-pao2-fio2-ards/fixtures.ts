import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { Pao2Fio2Input, Pao2Fio2Result } from "./schema";

export const fixtures: Array<ClinicalFixture<Pao2Fio2Input, Pao2Fio2Result>> = [
  {
    id: "pf-moderate",
    label: "Hipoxemia moderada",
    description: "PaO2 80 em FiO2 40% resulta em P/F 200 a 1.000 m, antes do ajuste de altitude.",
    input: {
      isAdult: true,
      pao2MmHg: 80,
      fio2: 0.4,
      isIntubatedWithPeepAtLeast5: true,
      altitudeMeters: 1000,
      barometricPressureMmHg: 632,
    },
    expected: {
      title: "Relação PaO2/FiO2",
      value: 200,
      unit: "mmHg",
      tone: "warning",
      ratio: 200,
      fio2Fraction: 0.4,
      correctedFio2Fraction: 0.4,
      altitudeCorrected: false,
      classificationStatus: "formal",
      severity: "moderate",
      metrics: [
        { label: "PaO2", value: 80, unit: "mmHg" },
        { label: "FiO2 informada", value: "40%" },
        { label: "Intubado + PEEP >=5", value: "sim" },
      ],
      breakdown: [
        { label: "P/F", value: 200, unit: "mmHg" },
        { label: "Faixa de oxigenação", value: "hipoxemia moderada" },
      ],
      interpretation: {
        severity: "moderate",
        summary:
          "Relação P/F 200 mmHg: hipoxemia moderada, faixa formal de gravidade para SARA intubada.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use para quantificar oxigenação e acompanhar tendência em conjunto com FiO2, modo ventilatório, PEEP, imagem e causa da insuficiência respiratória.",
          "Em não intubados, P/F <=300 integra o critério de oxigenação somente com CNAF >=30 L/min ou VNI/CPAP com pressão expiratória >=5 cmH2O; as faixas de gravidade não estão validadas nesse grupo.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A relação P/F isolada não diagnostica SARA. A Definição Global também exige fator predisponente, início em até uma semana, imagem bilateral e edema não explicado primariamente por causa cardiogênica/sobrecarga.",
          },
          {
            level: "info",
            message:
              "O ajuste requer altitude acima de 1.000 m e pressão barométrica local. A relação está sem ajuste. Meça após pelo menos 30 minutos sem mudança de FiO2 ou fluxo.",
          },
        ],
      },
    },
  },
];
