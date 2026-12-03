import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { TimiNsteInput, TimiNsteResult } from "./schema";

export const timiNsteBaseInput: TimiNsteInput = {
  isAgeAtLeast65: false,
  hasAtLeastThreeCadRiskFactors: false,
  hasKnownCadStenosisAtLeast50Percent: false,
  hasAspirinUseInPastSevenDays: false,
  hasSevereAnginaInPast24Hours: false,
  hasStDeviationAtLeastHalfMm: false,
  hasPositiveCardiacMarker: false,
};

export const fixtures: ClinicalFixture<TimiNsteInput, TimiNsteResult>[] = [
  {
    id: "intermediate-nste-acs",
    label: "TIMI intermediário",
    input: {
      ...timiNsteBaseInput,
      isAgeAtLeast65: true,
      hasAtLeastThreeCadRiskFactors: true,
      hasPositiveCardiacMarker: true,
    },
    expected: {
      title: "TIMI UA/NSTEMI",
      value: 3,
      unit: "pontos",
      tone: "warning",
      score: 3,
      riskBand: "intermediate",
      eventRiskPercent: 13.2,
      metrics: [
        { label: "Desfecho composto em 14 dias", value: 13.2, unit: "%" },
        { label: "Faixa no PCDT brasileiro", value: "intermediário" },
      ],
      breakdown: [
        { label: "Idade >=65 anos", value: "sim", points: 1 },
        { label: ">=3 fatores de risco para DAC", value: "sim", points: 1 },
        { label: "DAC conhecida com estenose >=50%", value: "não", points: 0 },
        { label: "Uso de AAS nos últimos 7 dias", value: "não", points: 0 },
        { label: ">=2 episódios de angina em 24h", value: "não", points: 0 },
        { label: "Desvio de ST >=0,5 mm", value: "não", points: 0 },
        { label: "Marcador cardíaco positivo", value: "sim", points: 1 },
      ],
      interpretation: {
        severity: "moderate",
        summary:
          "TIMI 3/7 para IAM sem supra/angina instável; risco intermediário segundo as faixas do PCDT brasileiro e risco de desfecho composto em 14 dias de 13.2% na coorte original.",
        recommendationLevel: "consider",
        recommendations: [
          "Use junto com ECG seriado, troponina, GRACE, instabilidade clínica, sangramento e estratégia invasiva local.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "TIMI UA/NSTEMI estima morte, IAM novo/recorrente ou isquemia recorrente grave com revascularização urgente.",
          },
          {
            level: "caution",
            message:
              "Pontuação baixa não exclui síndrome coronariana aguda e não autoriza alta isoladamente; mantenha avaliação clínica, ECG e troponina seriados.",
          },
          {
            level: "info",
            message:
              "As faixas baixo/intermediário/alto seguem o PCDT federal (0-2, 3-4 e 5-7). Os percentuais exibidos preservam os valores com uma casa decimal da publicação original TIMI 11B.",
          },
          {
            level: "caution",
            message:
              "Diretrizes atuais mantêm o TIMI como escore prognóstico, mas o GRACE oferece melhor discriminação para mortalidade; use o TIMI como complemento, não como decisão isolada de estratégia invasiva.",
          },
        ],
      },
    },
  },
];
