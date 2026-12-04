import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { ScoradInput, ScoradResult } from "./schema";

export const fixtures: ClinicalFixture<ScoradInput, ScoradResult>[] = [
  {
    id: "clear-scorad-example",
    label: "SCORAD limpo",
    input: {
      extentPercent: 0,
      erythema: 0,
      edemaPapulation: 0,
      oozingCrusting: 0,
      excoriation: 0,
      lichenification: 0,
      dryness: 0,
      pruritus: 0,
      sleepLoss: 0,
    },
    expected: {
      title: "SCORAD",
      value: 0,
      unit: "pontos",
      tone: "success",
      score: 0,
      intensityScore: 0,
      subjectiveScore: 0,
      severityBand: "clear",
      interpretation: {
        severity: "none",
        summary: "SCORAD 0: dermatite atópica limpa.",
        recommendationLevel: "consider",
        recommendations: [
          "Use em conjunto com exame dermatológico, impacto funcional, infecção secundária e resposta ao tratamento.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "SCORAD é uma medida de gravidade da dermatite atópica, não um teste diagnóstico nem uma decisão terapêutica isolada. Em crianças pequenas, prurido e perda de sono podem exigir relato do cuidador.",
          },
          {
            level: "info",
            message:
              "As faixas exibidas seguem o PCDT brasileiro de 2025: limpa 0–9,9; leve 10–28,9; moderada 29–48,9; grave 49–103. Publicações internacionais podem usar cortes <25, 25–50 e >50; não misture essas classificações.",
          },
          {
            level: "info",
            message:
              "SCORAD e EASI são usados principalmente em ensaios clínicos e exigem avaliação clínica; considere também impacto funcional, qualidade de vida, sítios especiais e resposta ao tratamento.",
          },
          {
            level: "info",
            message:
              "Esta implementação calcula a fórmula a partir de valores numéricos; ela não reproduz diagramas ou formulários proprietários do SCORAD.",
          },
        ],
      },
    },
  },
  {
    id: "severe-scorad-example",
    label: "SCORAD grave por sinais e sintomas",
    input: {
      extentPercent: 30,
      erythema: 2,
      edemaPapulation: 1,
      oozingCrusting: 1,
      excoriation: 2,
      lichenification: 1,
      dryness: 2,
      pruritus: 8,
      sleepLoss: 5,
    },
    expected: {
      title: "SCORAD",
      value: 50.5,
      unit: "pontos",
      tone: "danger",
      score: 50.5,
      intensityScore: 9,
      subjectiveScore: 13,
      severityBand: "severe",
      interpretation: {
        severity: "high",
        summary: "SCORAD 50.5: dermatite atópica grave.",
        recommendationLevel: "consider",
        recommendations: [
          "Use em conjunto com exame dermatológico, impacto funcional, infecção secundária e resposta ao tratamento.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "SCORAD é uma medida de gravidade da dermatite atópica, não um teste diagnóstico nem uma decisão terapêutica isolada. Em crianças pequenas, prurido e perda de sono podem exigir relato do cuidador.",
          },
          {
            level: "info",
            message:
              "As faixas exibidas seguem o PCDT brasileiro de 2025: limpa 0–9,9; leve 10–28,9; moderada 29–48,9; grave 49–103. Publicações internacionais podem usar cortes <25, 25–50 e >50; não misture essas classificações.",
          },
          {
            level: "info",
            message:
              "SCORAD e EASI são usados principalmente em ensaios clínicos e exigem avaliação clínica; considere também impacto funcional, qualidade de vida, sítios especiais e resposta ao tratamento.",
          },
          {
            level: "info",
            message:
              "Esta implementação calcula a fórmula a partir de valores numéricos; ela não reproduz diagramas ou formulários proprietários do SCORAD.",
          },
        ],
      },
    },
  },
];
