import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { GoldmanInput, GoldmanResult } from "./schema";

export const classIvGoldmanInput: GoldmanInput = {
  ageYears: 75,
  hasS3GallopOrJvd: true,
  hasMiWithinSixMonths: true,
  hasMoreThanFivePvcsPerMinute: true,
  hasNonSinusRhythmOrPacs: true,
  hasEmergencyOperation: true,
  hasIntraperitonealIntrathoracicOrAorticOperation: true,
  hasImportantAorticStenosis: true,
  hasPoorGeneralMedicalCondition: true,
};

export const fixtures: ClinicalFixture<GoldmanInput, GoldmanResult>[] = [
  {
    id: "class-iv-goldman",
    label: "Índice de Goldman classe IV",
    input: classIvGoldmanInput,
    expected: {
      title: "Goldman",
      value: 53,
      unit: "pontos",
      tone: "danger",
      score: 53,
      riskClass: "IV",
      majorCardiacComplicationRiskPercent: 78,
      metrics: [
        { label: "Complicação cardíaca grave/óbito (coorte original)", value: 78, unit: "%" },
      ],
      breakdown: [
        { label: "Idade >70 anos", value: "sim", points: 5 },
        { label: "B3 ou turgência jugular", value: "sim", points: 11 },
        { label: "Infarto nos últimos 6 meses", value: "sim", points: 10 },
        { label: ">5 extrassístoles ventriculares/min", value: "sim", points: 7 },
        { label: "Ritmo não sinusal ou extrassístoles atriais", value: "sim", points: 7 },
        { label: "Cirurgia de emergência", value: "sim", points: 4 },
        { label: "Cirurgia intraperitoneal, intratorácica ou aórtica", value: "sim", points: 3 },
        { label: "Estenose aórtica importante", value: "sim", points: 3 },
        { label: "Estado geral ruim", value: "sim", points: 3 },
      ],
      interpretation: {
        severity: "critical",
        summary:
          "Índice de Goldman 53: classe IV, risco histórico ~78% de complicação cardíaca grave ou morte.",
        recommendationLevel: "consider",
        recommendations: [
          "Não use a classe isoladamente para autorizar, cancelar ou adiar uma cirurgia; integre urgência, risco do procedimento, capacidade funcional, condições cardiovasculares ativas e avaliação perioperatória contemporânea.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O índice original de Goldman (1977) foi derivado em 1.001 adultos (idade >40 anos) submetidos a procedimentos não cardíacos. As taxas históricas podem não se transportar para populações, procedimentos ou cuidados atuais.",
          },
          {
            level: "info",
            message:
              "A taxa exibida é a incidência observada na coorte original de complicações cardíacas graves com risco de vida ou morte cardíaca (incluindo infarto, edema pulmonar, arritmia ventricular e morte), não uma previsão individual de todos os eventos cardiovasculares.",
          },
          {
            level: "info",
            message:
              "Diretrizes SBC 2024, AHA/ACC 2024 e ESC 2022 citam ferramentas contemporâneas (por exemplo, RCRI, NSQIP/MICA ou AUB-HAS2 conforme o cenário) e avaliação clínica estruturada; este índice histórico não substitui essa avaliação.",
          },
        ],
      },
    },
  },
];
