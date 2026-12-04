import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { Spo2Fio2Input, Spo2Fio2Result } from "./schema";

export const fixtures: Array<ClinicalFixture<Spo2Fio2Input, Spo2Fio2Result>> = [
  {
    id: "sf-moderate",
    label: "S/F 235",
    description: "SpO2 94% em FiO2 40% fica no limiar aproximado de P/F 200.",
    input: {
      isAdult: true,
      spo2Percent: 94,
      fio2: 0.4,
      isIntubatedWithPeepAtLeast5: true,
      altitudeMeters: 1000,
      barometricPressureMmHg: 632,
    },
    expected: {
      title: "Relação SpO2/FiO2",
      value: 235,
      unit: "S/F",
      tone: "warning",
      sfRatio: 235,
      estimatedPao2Fio2Ratio: 203.6,
      fio2Fraction: 0.4,
      correctedFio2Fraction: 0.4,
      altitudeCorrected: false,
      classificationStatus: "formal",
      severity: "moderate",
      metrics: [
        { label: "SpO2", value: 94, unit: "%" },
        { label: "FiO2 informada", value: "40%" },
        { label: "P/F estimado", value: 203.6, unit: "mmHg" },
        { label: "Intubado + PEEP >=5", value: "sim" },
      ],
      breakdown: [
        { label: "S/F", value: 235 },
        { label: "Equação Rice", value: "P/F = (S/F - 64) / 0,84" },
        { label: "Faixa de oxigenação", value: "equivalente aproximado a hipoxemia moderada" },
      ],
      interpretation: {
        severity: "moderate",
        summary:
          "S/F 235: equivalente aproximado a hipoxemia moderada, faixa formal de gravidade para SARA intubada.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use como estimativa não invasiva quando gasometria arterial não está disponível; confirme com PaO2/FiO2 quando a decisão clínica depender do valor.",
          "Em não intubados, S/F <=315 integra o critério de oxigenação somente com CNAF >=30 L/min ou VNI/CPAP com pressão expiratória >=5 cmH2O; as faixas prognósticas permanecem incertas.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "S/F só é válido na Definição Global quando SpO2 <=97%. Verifique onda/sinal, posicionamento do sensor, perfusão, movimento, pigmentação cutânea e suspeita de dis-hemoglobinemia.",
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
