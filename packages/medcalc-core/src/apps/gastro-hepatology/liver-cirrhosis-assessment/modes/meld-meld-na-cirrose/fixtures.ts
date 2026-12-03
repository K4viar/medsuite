import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { MeldInput, MeldResult } from "./schema";

export const fixtures: ClinicalFixture<MeldInput, MeldResult>[] = [
  {
    id: "female-adult-with-hyponatremic-cirrhosis",
    label: "Mulher adulta com cirrose e hiponatremia",
    input: {
      ageYears: 45,
      registeredBeforeAge18: false,
      sex: "female",
      creatinineMgDl: 2,
      bilirubinMgDl: 3,
      inr: 1.8,
      sodiumMmolL: 130,
      albuminGdl: 2.5,
      hasDialysisAtLeastTwiceOrCvvhd24Hours: false,
    },
    expected: {
      title: "MELD 3.0 (SNT Brasil)",
      value: 30,
      unit: "pontos",
      tone: "danger",
      meld3Score: 30,
      meld3AdjustedScore: 30,
      meld3FormulaVariant: "adult",
      brazilianAgeAdjustmentApplied: false,
      meldScore: 24,
      meldNaScore: 28,
      sntLaboratoryBand: "seven-day",
      sodiumApplied: true,
      metrics: [
        { label: "MELD 3.0 bruto", value: 30, unit: "pontos" },
        { label: "MELD-Na 2016 (legado)", value: 28, unit: "pontos" },
        { label: "MELD laboratorial (legado)", value: 24, unit: "pontos" },
        { label: "Faixa laboratorial SNT", value: ">25 — renovação em 7 dias" },
      ],
      breakdown: [
        { label: "Equação MELD 3.0", value: "adulta (inscrição aos 18 anos ou mais)" },
        { label: "Creatinina usada no MELD 3.0", value: "2 mg/dL" },
        { label: "Creatinina usada no MELD-Na", value: "2 mg/dL" },
        { label: "Bilirrubina usada", value: "3 mg/dL" },
        { label: "INR usado", value: 1.8 },
        { label: "Sódio usado", value: "130 mmol/L" },
        { label: "Albumina usada", value: "2.5 g/dL" },
        { label: "Termo de sexo", value: 1.33 },
        { label: "Ajuste SNT para 12–18 anos", value: "não aplicado" },
      ],
      interpretation: {
        severity: "high",
        summary: "MELD 3.0 30; MELD-Na 2016 legado 28.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "MELD 3.0 bruto >25: no SNT, validade laboratorial de 7 dias, com exames colhidos nas últimas 48 horas.",
          "Use a pontuação oficial calculada pelo SIGA e a avaliação da equipe transplantadora para decisões de lista.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A Portaria GM/MS nº 8.041/2025, republicada em 2026, exige creatinina, bilirrubina, INR, sódio e albumina da mesma coleta.",
          },
          {
            level: "info",
            message:
              "A equação adolescente é definida por inscrição antes dos 18 anos e não usa sexo; separadamente, o ajuste brasileiro ×2 usa a idade atual de 12–18 anos.",
          },
          {
            level: "info",
            message:
              "MELD e MELD-Na 2016 são exibidos apenas para comparação histórica; o SNT brasileiro atual utiliza MELD 3.0.",
          },
          {
            level: "info",
            message:
              "As regras de alocação do OPTN/EUA não são intercambiáveis com o ajuste etário e as janelas administrativas do SNT brasileiro.",
          },
          {
            level: "caution",
            message:
              "Datas de validade e renovação, situações especiais, urgência máxima, tempo de lista e demais regras de alocação não são calculados aqui.",
          },
        ],
      },
    },
  },
];
