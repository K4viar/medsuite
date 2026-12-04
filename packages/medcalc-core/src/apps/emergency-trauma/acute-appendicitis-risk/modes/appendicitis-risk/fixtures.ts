import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { AppendicitisRiskInput, AppendicitisRiskResult } from "./schema";

export const fixtures: ClinicalFixture<AppendicitisRiskInput, AppendicitisRiskResult>[] = [
  {
    id: "low-risk-uncomplicated-screen",
    label: "Sem achados AIR pontuáveis",
    description: "Exemplo independente de pontuação 0 na zona baixa revisada.",
    input: {
      vomiting: false,
      rightLowerQuadrantPain: false,
      reboundOrDefense: "none",
      temperatureC: 37,
      neutrophilPercent: 69.9,
      wbc: 9.9,
      crp: 9.9,
    },
    expected: {
      title: "AIR Score",
      value: 0,
      unit: "pontos",
      tone: "success",
      score: 0,
      riskBand: "low",
      metrics: [{ label: "Zona AIR revisada", value: "Baixa (0–3)" }],
      components: {
        vomiting: 0,
        rightLowerQuadrantPain: 0,
        reboundOrDefense: 0,
        temperature: 0,
        neutrophils: 0,
        wbc: 0,
        crp: 0,
      },
      breakdown: [
        { label: "Vômitos", value: "Ausente", points: 0 },
        { label: "Dor em fossa ilíaca direita", value: "Ausente", points: 0 },
        { label: "Descompressão/defesa", value: "Ausente", points: 0 },
        { label: "Temperatura corporal", value: 37, unit: "°C", points: 0 },
        { label: "Neutrófilos", value: 69.9, unit: "%", points: 0 },
        { label: "Leucócitos", value: 9.9, unit: "×10⁹/L", points: 0 },
        { label: "PCR", value: 9.9, unit: "mg/L", points: 0 },
      ],
      interpretation: {
        severity: "low",
        summary: "AIR Score 0/12: baixa probabilidade (0–3).",
        recommendationLevel: "none",
        recommendations: [
          "Zona baixa revisada (0–3): apendicite complicada é improvável, mas apendicite não está excluída. Considere seguimento/reavaliação planejada e orientação de retorno se o paciente estiver estável.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A revisão prospectiva incluiu pacientes com mais de 5 anos, mas as diretrizes dão maior suporte ao AIR em adultos. Em crianças, não diagnostique por escore isolado e prefira ultrassonografia quando houver indicação de imagem.",
          },
          {
            level: "caution",
            message:
              "Na gestação, em idosos, pessoas imunossuprimidas ou com apresentação atípica, use uma via diagnóstica própria. Instabilidade ou sinais de peritonite exigem avaliação urgente sem aguardar escore ou imagem.",
          },
        ],
      },
    },
  },
  {
    id: "intermediate-vomiting-defense",
    label: "Vômitos com defesa intensa",
    description: "Exemplo independente de pontuação 4 na zona intermediária revisada.",
    input: {
      vomiting: true,
      rightLowerQuadrantPain: false,
      reboundOrDefense: "strong",
      temperatureC: 37,
      neutrophilPercent: 60,
      wbc: 8,
      crp: 5,
    },
    expected: {
      title: "AIR Score",
      value: 4,
      unit: "pontos",
      tone: "warning",
      score: 4,
      riskBand: "intermediate",
      metrics: [{ label: "Zona AIR revisada", value: "Intermediária (4–8)" }],
      components: {
        vomiting: 1,
        rightLowerQuadrantPain: 0,
        reboundOrDefense: 3,
        temperature: 0,
        neutrophils: 0,
        wbc: 0,
        crp: 0,
      },
      breakdown: [
        { label: "Vômitos", value: "Presente", points: 1 },
        { label: "Dor em fossa ilíaca direita", value: "Ausente", points: 0 },
        { label: "Descompressão/defesa", value: "Intensa", points: 3 },
        { label: "Temperatura corporal", value: 37, unit: "°C", points: 0 },
        { label: "Neutrófilos", value: 60, unit: "%", points: 0 },
        { label: "Leucócitos", value: 8, unit: "×10⁹/L", points: 0 },
        { label: "PCR", value: 5, unit: "mg/L", points: 0 },
      ],
      interpretation: {
        severity: "moderate",
        summary: "AIR Score 4/12: probabilidade intermediária (4–8).",
        recommendationLevel: "consider",
        recommendations: [
          "Zona intermediária (4–8): realize exame seriado e investigação diagnóstica oportuna, geralmente com imagem conforme idade, sexo, gestação e protocolo local.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A revisão prospectiva incluiu pacientes com mais de 5 anos, mas as diretrizes dão maior suporte ao AIR em adultos. Em crianças, não diagnostique por escore isolado e prefira ultrassonografia quando houver indicação de imagem.",
          },
          {
            level: "caution",
            message:
              "Na gestação, em idosos, pessoas imunossuprimidas ou com apresentação atípica, use uma via diagnóstica própria. Instabilidade ou sinais de peritonite exigem avaliação urgente sem aguardar escore ou imagem.",
          },
        ],
      },
    },
  },
  {
    id: "air-high-risk",
    label: "AIR high risk",
    input: {
      vomiting: true,
      rightLowerQuadrantPain: true,
      reboundOrDefense: "strong",
      temperatureC: 38.5,
      neutrophilPercent: 85,
      wbc: 15,
      crp: 50,
    },
    expected: {
      title: "AIR Score",
      value: 12,
      unit: "pontos",
      tone: "danger",
      score: 12,
      riskBand: "high",
      metrics: [{ label: "Zona AIR revisada", value: "Alta (9–12)" }],
      breakdown: [
        { label: "Vômitos", value: "Presente", points: 1 },
        { label: "Dor em fossa ilíaca direita", value: "Presente", points: 1 },
        { label: "Descompressão/defesa", value: "Intensa", points: 3 },
        { label: "Temperatura corporal", value: 38.5, unit: "°C", points: 1 },
        { label: "Neutrófilos", value: 85, unit: "%", points: 2 },
        { label: "Leucócitos", value: 15, unit: "×10⁹/L", points: 2 },
        { label: "PCR", value: 50, unit: "mg/L", points: 2 },
      ],
      components: {
        vomiting: 1,
        rightLowerQuadrantPain: 1,
        reboundOrDefense: 3,
        temperature: 1,
        neutrophils: 2,
        wbc: 2,
        crp: 2,
      },
      interpretation: {
        severity: "high",
        summary: "AIR Score 12/12: alta probabilidade (9–12).",
        recommendationLevel: "recommend",
        recommendations: [
          "Zona alta (9–12): solicite avaliação cirúrgica imediata e individualize a imagem; o AIR isolado não define apendicectomia nem diferencia com segurança doença complicada.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A revisão prospectiva incluiu pacientes com mais de 5 anos, mas as diretrizes dão maior suporte ao AIR em adultos. Em crianças, não diagnostique por escore isolado e prefira ultrassonografia quando houver indicação de imagem.",
          },
          {
            level: "caution",
            message:
              "Na gestação, em idosos, pessoas imunossuprimidas ou com apresentação atípica, use uma via diagnóstica própria. Instabilidade ou sinais de peritonite exigem avaliação urgente sem aguardar escore ou imagem.",
          },
        ],
      },
    },
  },
];
