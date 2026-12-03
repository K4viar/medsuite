import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { News2Input, News2Result } from "./schema";

export const fixtures: ClinicalFixture<News2Input, News2Result>[] = [
  {
    id: "high-risk-news2",
    label: "NEWS2 de alto risco",
    input: {
      ageYears: 68,
      isPregnant: false,
      hasSpinalCordInjury: false,
      respiratoryRate: 28,
      oxygenSaturationPercent: 90,
      spo2Scale: "scale-1",
      supplementalOxygen: true,
      temperatureC: 35,
      systolicBp: 88,
      heartRate: 132,
      consciousness: "new-confusion",
    },
    expected: {
      title: "NEWS2",
      value: 20,
      unit: "pontos",
      tone: "danger",
      score: 20,
      riskBand: "high",
      metrics: [
        { label: "Estrato", value: "alto risco" },
        { label: "Escala SpO₂", value: "Escala 1 (padrão)" },
      ],
      breakdown: [
        { label: "FR", value: "28 irpm", points: 3 },
        { label: "SpO₂", value: "90%", points: 3 },
        { label: "Oxigênio suplementar", value: "sim", points: 2 },
        { label: "Temperatura", value: "35 °C", points: 3 },
        { label: "PAS", value: "88 mmHg", points: 3 },
        { label: "FC", value: "132 bpm", points: 3 },
        { label: "Consciência", value: "Nova confusão", points: 3 },
      ],
      interpretation: {
        severity: "critical",
        summary: "NEWS2 20: alto risco.",
        recommendationLevel: "urgent",
        recommendations: [
          "Mantenha monitorização contínua dos sinais vitais; se o registro não for contínuo, repita-o ao menos a cada 30 minutos inicialmente.",
          "Solicite avaliação emergencial em até 30 minutos por equipe com competências em cuidados críticos, incluindo manejo avançado de via aérea; se não houver melhora, obtenha revisão por clínico sênior em até 60 minutos.",
          "Considere unidade de maior dependência ou UTI e documente o horário do escalonamento, da resposta, da avaliação e do plano.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "NEWS2 é destinado a pacientes com 16 anos ou mais e não deve ser usado durante a gestação.",
          },
          {
            level: "info",
            message:
              "Julgamento clínico e preocupação com deterioração devem sempre prevalecer. Os tempos exibidos são a resposta hospitalar do RCP; limiares de ação na comunidade não foram definidos e o protocolo institucional local deve prevalecer.",
          },
          {
            level: "caution",
            message:
              "No Brasil, o NEWS2 foi adaptado transculturalmente, mas os fluxos de resposta são institucionais. O protocolo HC-UFTM/Ebserh de 2024, por exemplo, usa um fluxo local; não substitua o protocolo da sua instituição por estas recomendações genéricas do RCP.",
          },
        ],
      },
    },
  },
];
