import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { TimiStemiInput, TimiStemiResult } from "./schema";

export const timiStemiBaseInput: TimiStemiInput = {
  ageBand: "under-65",
  hasDiabetesHypertensionOrAngina: false,
  hasSystolicBpLessThan100: false,
  hasHeartRateGreaterThan100: false,
  hasKillipClassIiToIv: false,
  hasWeightLessThan67Kg: false,
  hasAnteriorStElevationOrLbbb: false,
  hasTimeToTreatmentGreaterThanFourHours: false,
};

export const fixtures: ClinicalFixture<TimiStemiInput, TimiStemiResult>[] = [
  {
    id: "high-risk-stemi",
    label: "TIMI STEMI alto risco",
    input: {
      ...timiStemiBaseInput,
      ageBand: "75-or-older",
      hasSystolicBpLessThan100: true,
      hasHeartRateGreaterThan100: true,
      hasKillipClassIiToIv: true,
    },
    expected: {
      title: "TIMI STEMI",
      value: 10,
      unit: "pontos",
      tone: "danger",
      score: 10,
      riskBand: "high",
      mortalityRiskPercent: 35.9,
      metrics: [
        { label: "Mortalidade em 30 dias - coorte original", value: 35.9, unit: "%" },
        { label: "Faixa no PCDT brasileiro", value: "alto" },
      ],
      breakdown: [
        { label: "Idade", value: "75-or-older", points: 3 },
        { label: "Diabetes, hipertensão ou angina", value: "não", points: 0 },
        { label: "PAS <100 mmHg", value: "sim", points: 3 },
        { label: "FC >100 bpm", value: "sim", points: 2 },
        { label: "Killip II-IV", value: "sim", points: 2 },
        { label: "Peso <67 kg", value: "não", points: 0 },
        { label: "Supra anterior ou BRE", value: "não", points: 0 },
        { label: "Tempo até tratamento >4h", value: "não", points: 0 },
      ],
      interpretation: {
        severity: "high",
        summary:
          "TIMI STEMI 10/14; risco alto segundo as faixas do PCDT brasileiro e mortalidade em 30 dias de ~35.9% na coorte fibrinolítica original.",
        recommendationLevel: "consider",
        recommendations: [
          "Use como estratificação complementar sem atrasar reperfusão e manejo de IAM com supra.",
        ],
        warnings: [
          {
            level: "danger",
            message:
              "O escore nunca deve atrasar angioplastia primária, fibrinólise indicada ou suporte hemodinâmico.",
          },
          {
            level: "caution",
            message:
              "A estimativa de 30 dias foi derivada em pacientes elegíveis para fibrinólise no InTIME II. A calibração pode diferir em populações contemporâneas tratadas predominantemente com angioplastia primária.",
          },
          {
            level: "info",
            message:
              "O PCDT federal reproduz os mesmos pontos, mas apresenta outra tabela de mortalidade intrahospitalar, internamente não monotônica entre 0 e 1 ponto. Para não misturar desfechos nem propagar esse dado sem validação, o percentual exibido permanece o de mortalidade em 30 dias da fonte original.",
          },
        ],
      },
    },
  },
];
