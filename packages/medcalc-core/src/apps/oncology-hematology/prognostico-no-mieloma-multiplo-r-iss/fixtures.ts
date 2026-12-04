import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { RIssInput, RIssResult } from "./schema";

export const fixtures: ClinicalFixture<RIssInput, RIssResult>[] = [
  {
    id: "r-iss-stage-iii",
    label: "R-ISS III por ISS III e LDH elevado",
    input: {
      beta2MicroglobulinMgL: 6,
      albuminGdl: 3,
      ldhStatus: "elevated",
      hasHighRiskCytogenetics: false,
    },
    expected: {
      title: "R-ISS mieloma múltiplo",
      value: "R-ISS III",
      tone: "danger",
      issStage: "III",
      rIssStage: "III",
      metrics: [
        { label: "ISS basal", value: "III" },
        { label: "LDH", value: "elevado" },
        { label: "Citogenética de alto risco", value: "ausente" },
      ],
      breakdown: [
        { label: "β2-microglobulina", value: "6 mg/L" },
        { label: "Albumina", value: "3 g/dL" },
        { label: "LDH", value: "elevado" },
        { label: "Citogenética alto risco", value: "não" },
      ],
      interpretation: {
        severity: "high",
        summary: "R-ISS III para mieloma múltiplo recém-diagnosticado.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use como estratificação prognóstica junto com avaliação hematológica, elegibilidade terapêutica e critérios atualizados de risco molecular.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O R-ISS clássico (IMWG 2015) foi validado em mieloma múltiplo recém-diagnosticado; não transforma o estágio em indicação terapêutica e não substitui a avaliação hematológica.",
          },
          {
            level: "info",
            message:
              "No R-ISS clássico, alto risco citogenético significa del(17p), t(4;14) ou t(14;16) detectadas por FISH em plasmócitos; ganho/amplificação 1q e outras alterações não mudam este escore.",
          },
          {
            level: "caution",
            message:
              "O R2-ISS (EMN/HARMONY 2022) refina sobretudo o grupo R-ISS II e acrescenta ganho/amplificação 1q, além de ponderar ISS, del(17p), LDH e t(4;14); não é calculado por este módulo e não deve ser misturado ao R-ISS.",
          },
          {
            level: "caution",
            message:
              "A definição de alto risco IMS/IMWG 2025 é mais ampla que os três marcadores do R-ISS. O PCDT brasileiro (Portaria Conjunta SAES/SCTIE nº 90/2026, seção 3.4, Quadro 2) descreve o R-ISS para estadiamento. Discuta a avaliação molecular atual com hematologia.",
          },
        ],
      },
    },
  },
];
