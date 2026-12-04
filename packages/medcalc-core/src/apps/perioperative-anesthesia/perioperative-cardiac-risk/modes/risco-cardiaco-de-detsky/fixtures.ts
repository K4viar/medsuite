import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { DetskyInput, DetskyResult } from "./schema";

export const highRiskDetskyInput: DetskyInput = {
  ageYears: 75,
  miTiming: "within-6-months",
  hasUnstableAnginaWithinSixMonths: true,
  anginaStatus: "ccs-iv",
  pulmonaryEdemaTiming: "within-week",
  hasSuspectedCriticalAorticStenosis: true,
  hasNonSinusRhythmOrMoreThanPacs: true,
  hasMoreThanFivePvcsPerMinute: true,
  hasEmergencySurgery: true,
  hasPoorGeneralMedicalStatus: true,
};

export const fixtures: ClinicalFixture<DetskyInput, DetskyResult>[] = [
  {
    id: "high-risk-detsky",
    label: "Risco perioperatório cardíaco alto",
    input: highRiskDetskyInput,
    expected: {
      title: "Detsky",
      value: 100,
      unit: "pontos",
      tone: "danger",
      score: 100,
      riskClass: "III",
      metrics: [{ label: "Classe de risco", value: "III" }],
      breakdown: [
        { label: "Idade >70 anos", value: "sim", points: 5 },
        { label: "Infarto prévio", value: "≤6 meses", points: 10 },
        { label: "Angina instável nos últimos 6 meses", value: "sim", points: 10 },
        { label: "Angina", value: "CCS IV", points: 20 },
        { label: "Edema pulmonar alveolar", value: "≤1 semana", points: 10 },
        { label: "Estenose aórtica crítica suspeita", value: "sim", points: 20 },
        { label: "Ritmo não sinusal ou extrassístoles atriais", value: "sim", points: 5 },
        { label: ">5 extrassístoles ventriculares/min", value: "sim", points: 5 },
        { label: "Cirurgia de emergência", value: "sim", points: 10 },
        { label: "Estado geral ruim", value: "sim", points: 5 },
      ],
      interpretation: {
        severity: "high",
        summary: "Índice de Detsky 100: classe III, risco histórico alto.",
        recommendationLevel: "consider",
        recommendations: [
          "Não use a classe isoladamente para autorizar, cancelar ou adiar uma cirurgia; integre urgência, risco do procedimento, capacidade funcional, condições cardiovasculares ativas e avaliação perioperatória contemporânea.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O índice modificado de Detsky (1986) foi derivado/validado em adultos com idade ≥40 anos encaminhados para avaliação antes de cirurgia não cardíaca. As estimativas podem não se transportar para populações, procedimentos ou cuidados atuais.",
          },
          {
            level: "info",
            message:
              "O endpoint histórico inclui infarto, edema pulmonar agudo, taquicardia ou fibrilação ventricular que exigisse cardioversão, morte cardíaca e piora ou novo quadro de insuficiência cardíaca/coronária; a classe não é uma probabilidade individual.",
          },
          {
            level: "info",
            message:
              "No algoritmo ACP histórico, classes II e III foram tratadas como maior risco; classe I ainda dependia de variáveis clínicas adicionais. Diretrizes SBC 2024, AHA/ACC 2024 e ESC 2022 priorizam avaliação clínica estruturada e ferramentas contemporâneas conforme o cenário.",
          },
        ],
      },
    },
  },
];
