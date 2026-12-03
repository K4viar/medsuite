import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { PapInput, PapResult } from "./schema";

export const papBaseInput: PapInput = {
  hasDyspnea: false,
  hasAnorexia: false,
  kpsBand: "at-least-30",
  clinicalPredictionWeeks: "over-12",
  wbcBand: "4.8-to-8.5",
  lymphocytePercentBand: "20-to-40",
};

export const fixtures: ClinicalFixture<PapInput, PapResult>[] = [
  {
    id: "pap-group-c",
    label: "Grupo C",
    input: {
      hasDyspnea: true,
      hasAnorexia: true,
      kpsBand: "10-20",
      clinicalPredictionWeeks: "1-2",
      wbcBand: "over-11",
      lymphocytePercentBand: "less-than-12",
    },
    expected: {
      title: "PaP",
      value: 17.5,
      unit: "pontos",
      tone: "danger",
      score: 17.5,
      riskGroup: "C",
      breakdown: [
        { label: "Dispneia", value: "sim", points: 1 },
        { label: "Anorexia", value: "sim", points: 1.5 },
        { label: "Karnofsky", value: "KPS 10–20%", points: 2.5 },
        { label: "Predição clínica", value: "1–2 semanas", points: 8.5 },
        { label: "Leucócitos", value: ">11 × 10⁹/L", points: 1.5 },
        { label: "Linfócitos", value: "<12%", points: 2.5 },
      ],
      interpretation: {
        severity: "high",
        summary: "PaP 17.5; grupo C, sobrevida em 30 dias <30%.",
        recommendationLevel: "consider",
        recommendations: [
          "Use como apoio à comunicação prognóstica em câncer avançado, alinhando incerteza, evolução longitudinal e objetivos de cuidado.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "As categorias PaP são probabilidades populacionais de sobrevida em 30 dias (>70%, 30–70% ou <30%), não um prazo individual.",
          },
          {
            level: "caution",
            message:
              "PaP depende de uma predição clínica subjetiva e foi validado principalmente em câncer avançado; reavalie a trajetória e não use o escore isoladamente para limitar tratamento, reanimação ou acesso a cuidados.",
          },
        ],
      },
    },
  },
];
