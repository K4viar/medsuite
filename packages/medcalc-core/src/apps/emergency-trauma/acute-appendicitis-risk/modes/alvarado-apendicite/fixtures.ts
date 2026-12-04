import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { AlvaradoInput, AlvaradoResult } from "./schema";

export const fixtures: ClinicalFixture<AlvaradoInput, AlvaradoResult>[] = [
  {
    id: "low-risk-negative-exam",
    label: "Sem critérios clínicos ou laboratoriais pontuáveis",
    description:
      "Exemplo independente de pontuação 0: os itens negativos foram avaliados explicitamente.",
    input: {
      migrationToRightLowerQuadrant: false,
      anorexia: false,
      nauseaOrVomiting: false,
      rightLowerQuadrantTenderness: false,
      reboundPain: false,
      temperatureC: 37.2,
      wbc: 10,
      leftShiftOrNeutrophilia: false,
    },
    expected: {
      title: "Alvarado",
      value: 0,
      unit: "pontos",
      tone: "success",
      score: 0,
      riskBand: "low",
      metrics: [{ label: "Faixa original", value: "Abaixo de 5" }],
      breakdown: [
        { label: "Migração para FID", value: "Ausente", points: 0 },
        { label: "Anorexia", value: "Ausente", points: 0 },
        { label: "Náuseas ou vômitos", value: "Ausente", points: 0 },
        { label: "Dor à palpação em FID", value: "Ausente", points: 0 },
        { label: "Descompressão dolorosa", value: "Ausente", points: 0 },
        { label: "Temperatura oral", value: 37.2, unit: "°C", points: 0 },
        { label: "Leucócitos", value: 10, unit: "×10⁹/L", points: 0 },
        { label: "Desvio à esquerda ou neutrófilos segmentados >75%", value: "Ausente", points: 0 },
      ],
      interpretation: {
        severity: "low",
        summary: "Alvarado 0/10: abaixo do corte de 5.",
        recommendationLevel: "none",
        recommendations: [
          "Pontuação abaixo de 5 reduz a probabilidade, mas não exclui apendicite se o quadro for precoce, atípico ou estiver evoluindo; planeje reavaliação e orientação de retorno.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O Alvarado ≥7 não tem especificidade suficiente para confirmar apendicite em adultos. Em mulheres e crianças, a calibração é menos confiável; em pediatria, não faça o diagnóstico por escore isolado.",
          },
          {
            level: "caution",
            message:
              "Na gestação, em idosos, pessoas imunossuprimidas ou com apresentação atípica, use uma via diagnóstica própria. Instabilidade ou sinais de peritonite exigem avaliação urgente sem aguardar o escore.",
          },
        ],
      },
    },
  },
  {
    id: "intermediate-compatible",
    label: "Dor localizada com descompressão e leucocitose",
    description: "Exemplo independente de pontuação 6 na faixa compatível original.",
    input: {
      migrationToRightLowerQuadrant: true,
      anorexia: false,
      nauseaOrVomiting: false,
      rightLowerQuadrantTenderness: true,
      reboundPain: true,
      temperatureC: 37.2,
      wbc: 10.1,
      leftShiftOrNeutrophilia: false,
    },
    expected: {
      title: "Alvarado",
      value: 6,
      unit: "pontos",
      tone: "warning",
      score: 6,
      riskBand: "compatible",
      metrics: [{ label: "Faixa original", value: "Compatível (5–6)" }],
      breakdown: [
        { label: "Migração para FID", value: "Presente", points: 1 },
        { label: "Anorexia", value: "Ausente", points: 0 },
        { label: "Náuseas ou vômitos", value: "Ausente", points: 0 },
        { label: "Dor à palpação em FID", value: "Presente", points: 2 },
        { label: "Descompressão dolorosa", value: "Presente", points: 1 },
        { label: "Temperatura oral", value: 37.2, unit: "°C", points: 0 },
        { label: "Leucócitos", value: 10.1, unit: "×10⁹/L", points: 2 },
        { label: "Desvio à esquerda ou neutrófilos segmentados >75%", value: "Ausente", points: 0 },
      ],
      interpretation: {
        severity: "moderate",
        summary: "Alvarado 6/10: faixa original compatível (5–6).",
        recommendationLevel: "consider",
        recommendations: [
          "Faixa compatível da classificação original: mantenha observação clínica, exame seriado e investigação por imagem conforme idade, sexo, gestação e protocolo local.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O Alvarado ≥7 não tem especificidade suficiente para confirmar apendicite em adultos. Em mulheres e crianças, a calibração é menos confiável; em pediatria, não faça o diagnóstico por escore isolado.",
          },
          {
            level: "caution",
            message:
              "Na gestação, em idosos, pessoas imunossuprimidas ou com apresentação atípica, use uma via diagnóstica própria. Instabilidade ou sinais de peritonite exigem avaliação urgente sem aguardar o escore.",
          },
        ],
      },
    },
  },
  {
    id: "classic-high-risk",
    label: "Dor migratória com defesa e leucocitose",
    input: {
      migrationToRightLowerQuadrant: true,
      anorexia: true,
      nauseaOrVomiting: true,
      rightLowerQuadrantTenderness: true,
      reboundPain: true,
      temperatureC: 37.3,
      wbc: 10.1,
      leftShiftOrNeutrophilia: true,
    },
    expected: {
      title: "Alvarado",
      value: 10,
      unit: "pontos",
      tone: "danger",
      score: 10,
      riskBand: "veryProbable",
      metrics: [{ label: "Faixa original", value: "Muito provável (9–10)" }],
      breakdown: [
        { label: "Migração para FID", value: "Presente", points: 1 },
        { label: "Anorexia", value: "Presente", points: 1 },
        { label: "Náuseas ou vômitos", value: "Presente", points: 1 },
        { label: "Dor à palpação em FID", value: "Presente", points: 2 },
        { label: "Descompressão dolorosa", value: "Presente", points: 1 },
        { label: "Temperatura oral", value: 37.3, unit: "°C", points: 1 },
        { label: "Leucócitos", value: 10.1, unit: "×10⁹/L", points: 2 },
        {
          label: "Desvio à esquerda ou neutrófilos segmentados >75%",
          value: "Presente",
          points: 1,
        },
      ],
      interpretation: {
        severity: "high",
        summary: "Alvarado 10/10: faixa original muito provável (9–10).",
        recommendationLevel: "recommend",
        recommendations: [
          "Faixa muito provável da classificação original: priorize avaliação cirúrgica imediata e defina a necessidade de imagem pelo contexto; o escore isolado não confirma o diagnóstico.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O Alvarado ≥7 não tem especificidade suficiente para confirmar apendicite em adultos. Em mulheres e crianças, a calibração é menos confiável; em pediatria, não faça o diagnóstico por escore isolado.",
          },
          {
            level: "caution",
            message:
              "Na gestação, em idosos, pessoas imunossuprimidas ou com apresentação atípica, use uma via diagnóstica própria. Instabilidade ou sinais de peritonite exigem avaliação urgente sem aguardar o escore.",
          },
        ],
      },
    },
  },
];
