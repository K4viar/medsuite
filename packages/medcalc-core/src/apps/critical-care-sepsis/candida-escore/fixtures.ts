import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { CandidaScoreInput, CandidaScoreResult } from "./schema";

export const fixtures: ClinicalFixture<CandidaScoreInput, CandidaScoreResult>[] = [
  {
    id: "at-or-above-threshold",
    label: "Escore 4 com sepse grave, colonização e NPT",
    input: {
      isAdult: true,
      isNonNeutropenic: true,
      hasAtLeastSevenDaysInIcu: true,
      isCandidaColonizationAssessed: true,
      hasSevereSepsis: true,
      hasSurgery: false,
      hasMultifocalCandidaColonization: true,
      hasTotalParenteralNutrition: true,
    },
    expected: {
      title: "Candida score",
      value: 4,
      unit: "pontos",
      tone: "warning",
      score: 4,
      screeningResult: "at-or-above-threshold",
      isAtOrAboveThreshold: true,
      metrics: [
        { label: "Ponto de corte do escore arredondado", value: "≥3 pontos" },
        {
          label: "Incidência em pacientes colonizados ou com candidíase invasiva (2009)",
          value: "16,8% para escore 4",
        },
      ],
      breakdown: [
        { label: "Sepse grave (Sepsis-2, termo histórico)", value: "sim", points: 2 },
        {
          label: "Admissão cirúrgica ou cirurgia de grande porte durante a UTI",
          value: "não",
          points: 0,
        },
        { label: "Colonização multifocal por Candida", value: "sim", points: 1 },
        { label: "Nutrição parenteral total", value: "sim", points: 1 },
      ],
      interpretation: {
        severity: "moderate",
        summary: "Candida score 4; resultado no ponto de corte ou acima dele.",
        recommendationLevel: "consider",
        recommendations: [
          "Use o resultado como apoio à avaliação de risco; integre culturas, sítios de colonização, evolução clínica, controle de foco, epidemiologia e protocolo antifúngico local.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Aplicabilidade restrita a adultos não neutropênicos, internados em UTI por pelo menos 7 dias e com colonização por Candida avaliada prospectivamente.",
          },
          {
            level: "info",
            message:
              "Sepse grave é o termo histórico Sepsis-2 usado no estudo original para sepse com disfunção orgânica; não o interprete como categoria atual Sepsis-3.",
          },
          {
            level: "caution",
            message:
              "O ponto de corte não é indicação autônoma para iniciar ou suspender antifúngico empírico e não confirma candidíase invasiva.",
          },
          {
            level: "info",
            message:
              "Diretrizes internacionais divergem: a ECMM/ISHAM/ASM 2025 considera terapia empírica em choque séptico ou deterioração com fatores adicionais, enquanto a ATS 2025 e a Surviving Sepsis Campaign 2026 desaconselham o uso empírico rotineiro e reservam decisões a casos selecionados.",
          },
          {
            level: "info",
            message:
              "Não foi confirmada diretriz nacional brasileira vigente que valide o Candida score como gatilho terapêutico; o protocolo Ebserh HC-UFMG de 2025 para infecções fúngicas invasivas também não o adota para essa finalidade.",
          },
        ],
      },
    },
  },
];
