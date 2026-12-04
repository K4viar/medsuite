import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { PpiInput, PpiResult } from "./schema";

export const ppiBaseInput: PpiInput = {
  ppsBand: "60-100",
  oralIntake: "normal",
  hasEdema: false,
  hasDyspneaAtRest: false,
  deliriumStatus: "absent",
};

export const fixtures: ClinicalFixture<PpiInput, PpiResult>[] = [
  {
    id: "short-survival-ppi",
    label: "PPI acima de 6",
    input: {
      ppsBand: "30-50",
      oralIntake: "mouthfuls-or-less",
      hasEdema: false,
      hasDyspneaAtRest: true,
      deliriumStatus: "absent",
    },
    expected: {
      title: "PPI",
      value: 8.5,
      unit: "pontos",
      tone: "danger",
      score: 8.5,
      prognosisBand: "less-than-three-weeks",
      breakdown: [
        { label: "PPS", value: "PPS 30–50%", points: 2.5 },
        { label: "Ingesta oral", value: "poucos goles ou menos", points: 2.5 },
        { label: "Edema", value: "não", points: 0 },
        { label: "Dispneia em repouso", value: "sim", points: 3.5 },
        { label: "Delirium", value: "ausente", points: 0 },
      ],
      interpretation: {
        severity: "high",
        summary: "PPI 8.5: sobrevida provavelmente <3 semanas.",
        recommendationLevel: "consider",
        recommendations: [
          "Use como apoio prognóstico em cuidados paliativos oncológicos, sempre junto da avaliação longitudinal e dos objetivos de cuidado.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "As faixas PPI (≤4: provavelmente >6 semanas; >4: <6 semanas; >6: <3 semanas) são estimativas populacionais, não um prazo individual; integre-as à trajetória clínica e à comunicação compartilhada.",
          },
          {
            level: "info",
            message:
              "No PPI, delirium atribuído exclusivamente a um único medicamento e potencialmente reversível recebe 0 ponto; delirium presente sem essa exclusão recebe 4 pontos.",
          },
          {
            level: "caution",
            message:
              "O PPI foi validado principalmente em câncer avançado; não use isoladamente para limitar tratamento, reanimação ou acesso a cuidados.",
          },
        ],
      },
    },
  },
];
