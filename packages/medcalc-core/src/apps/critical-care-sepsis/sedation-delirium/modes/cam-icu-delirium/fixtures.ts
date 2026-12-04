import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { CamIcuInput, CamIcuResult } from "./schema";

export const fixtures: ClinicalFixture<CamIcuInput, CamIcuResult>[] = [
  {
    id: "positive-cam-icu",
    label: "CAM-ICU positivo",
    input: {
      rassScore: -1,
      hasAcuteChangeOrFluctuation: true,
      saveAhaartErrorCount: 3,
      disorganizedThinkingErrorCount: 1,
    },
    expected: {
      title: "CAM-ICU",
      value: "positivo",
      tone: "warning",
      assessmentStatus: "positive",
      isCamIcuPositive: true,
      hasAlteredLevelOfConsciousness: true,
      breakdown: [
        { label: "Feature 1: mudança aguda ou curso flutuante", value: "presente" },
        { label: "Feature 2: desatenção", value: "3 erros — presente" },
        { label: "Feature 3: nível de consciência alterado", value: "presente (-1 - Sonolento)" },
        { label: "Feature 4: pensamento desorganizado", value: "1 erro — ausente" },
      ],
      interpretation: {
        severity: "none",
        summary: "CAM-ICU positivo: critérios de delirium presentes pelo algoritmo.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Investigue causas reversíveis, revise medicamentos e aplique o protocolo institucional de prevenção e manejo de delirium.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O algoritmo exige feature 1 e feature 2 (≥3 erros no teste de atenção), além de feature 3 ou feature 4 (≥2 erros nas perguntas/comando).",
          },
          {
            level: "info",
            message:
              "Feature 3 é derivada do RASS: qualquer valor diferente de 0 conta como nível de consciência alterado.",
          },
          {
            level: "caution",
            message:
              "CAM-ICU é triagem padronizada, não identifica a causa nem define tratamento farmacológico. A SCCM 2025 não recomenda a favor ou contra antipsicóticos para tratar delirium por evidência insuficiente.",
          },
        ],
      },
    },
  },
  {
    id: "unable-to-assess-rass-minus-4",
    label: "CAM-ICU não avaliável por RASS -4",
    input: {
      rassScore: -4,
    },
    expected: {
      title: "CAM-ICU",
      value: "não avaliável",
      tone: "info",
      assessmentStatus: "unable-to-assess",
      isCamIcuPositive: null,
      hasAlteredLevelOfConsciousness: null,
      breakdown: [{ label: "RASS", value: "-4 - Sedação profunda" }],
      interpretation: {
        severity: "none",
        summary: "CAM-ICU não avaliável: RASS -4 ou -5 exige interromper e reavaliar depois.",
        recommendationLevel: "not-applicable",
        recommendations: ["Reavalie o delirium quando o paciente estiver com RASS acima de -4."],
        warnings: [
          {
            level: "caution",
            message:
              "Não registre CAM-ICU negativo em paciente profundamente sedado ou inacordável.",
          },
        ],
      },
    },
  },
];
