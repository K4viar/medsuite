import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { AbgInterpreterInput, AbgInterpreterResult } from "./schema";

export const fixtures: Array<ClinicalFixture<AbgInterpreterInput, AbgInterpreterResult>> = [
  {
    id: "abg-metabolic-acidosis",
    label: "Acidose metabólica com compensação apropriada",
    description: "Winter aponta PaCO2 esperado de 24-28 mmHg.",
    input: {
      isAdult: true,
      isPregnant: false,
      ph: 7.25,
      paco2MmHg: 26,
      bicarbonateMeqL: 12,
      sodiumMeqL: 140,
      chlorideMeqL: 100,
      albuminGdl: 4,
    },
    expected: {
      title: "Gasometria arterial",
      value: "acidemia",
      tone: "warning",
      phStatus: "acidemia",
      primaryPattern: "acidose metabólica predominante",
      expectedCompensation:
        "PaCO2 esperado 24-28 mmHg; medido 26 mmHg, dentro da resposta respiratória esperada.",
      anionGap: 28,
      correctedAnionGap: 28,
      metrics: [
        { label: "pH", value: 7.25 },
        { label: "PaCO2", value: 26, unit: "mmHg" },
        { label: "HCO3", value: 12, unit: "mEq/L" },
        { label: "Ânion gap", value: 28, unit: "mEq/L" },
        { label: "AG corrigido", value: 28, unit: "mEq/L" },
      ],
      breakdown: [
        { label: "Estado do pH", value: "acidemia" },
        { label: "Padrão primário", value: "acidose metabólica predominante" },
        {
          label: "Compensação",
          value:
            "PaCO2 esperado 24-28 mmHg; medido 26 mmHg, dentro da resposta respiratória esperada.",
        },
        { label: "Ânion gap", value: 28, unit: "mEq/L" },
        { label: "AG corrigido por albumina", value: 28, unit: "mEq/L" },
      ],
      interpretation: {
        severity: "moderate",
        summary:
          "acidemia; acidose metabólica predominante. PaCO2 esperado 24-28 mmHg; medido 26 mmHg, dentro da resposta respiratória esperada.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Integre com eletrólitos, lactato/cetonas quando indicados, oxigenação, história clínica e tendência temporal.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Aplicação de apoio para gasometria arterial de adultos não gestantes. Não use estas faixas como se fossem arteriais em amostra venosa, capilar, fetal/umbilical, pediátrica ou na gestação.",
          },
          {
            level: "info",
            message:
              "As regras de compensação variam nas bordas entre fontes. Esta versão usa intervalos do Merck para distúrbios respiratórios e 0,7 × (HCO3 - 24) + 40 ± 2 mmHg para alcalose metabólica; a ATS publica fatores pontuais diferentes.",
          },
          {
            level: "caution",
            message:
              "Este interpretador usa regras de compensação simples; não substitui nomogramas, Stewart/strong ion, co-oximetria ou avaliação de intoxicações quando relevantes.",
          },
          {
            level: "info",
            message:
              "O intervalo de referência do ânion gap depende do analisador e do laboratório; compare o valor calculado com a faixa local antes de classificá-lo.",
          },
        ],
      },
    },
  },
  {
    id: "abg-compensated-chronic-respiratory-acidosis",
    label: "Acidose respiratória crônica compensada",
    description: "PaCO2 de 50 mmHg tem HCO3 crônico esperado de aproximadamente 27,5 mEq/L.",
    input: {
      isAdult: true,
      isPregnant: false,
      ph: 7.36,
      paco2MmHg: 50,
      bicarbonateMeqL: 27.5,
    },
    expected: {
      title: "Gasometria arterial",
      value: "pH na faixa usual",
      tone: "info",
      phStatus: "normal",
      primaryPattern: "acidose respiratória crônica compensada",
      expectedCompensation:
        "HCO3 esperado na acidose respiratória: agudo 25-26 mEq/L; crônico 27-28 mEq/L. HCO3 medido 27.5 mEq/L dentro da faixa crônica.",
      metrics: [
        { label: "pH", value: 7.36 },
        { label: "PaCO2", value: 50, unit: "mmHg" },
        { label: "HCO3", value: 27.5, unit: "mEq/L" },
      ],
      breakdown: [
        { label: "Estado do pH", value: "pH na faixa usual" },
        { label: "Padrão primário", value: "acidose respiratória crônica compensada" },
        {
          label: "Compensação",
          value:
            "HCO3 esperado na acidose respiratória: agudo 25-26 mEq/L; crônico 27-28 mEq/L. HCO3 medido 27.5 mEq/L dentro da faixa crônica.",
        },
      ],
      interpretation: {
        severity: "low",
        summary:
          "pH na faixa usual; acidose respiratória crônica compensada. HCO3 esperado na acidose respiratória: agudo 25-26 mEq/L; crônico 27-28 mEq/L. HCO3 medido 27.5 mEq/L dentro da faixa crônica.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Integre com eletrólitos, lactato/cetonas quando indicados, oxigenação, história clínica e tendência temporal.",
          "Com pH na faixa usual e PaCO2/HCO3 anormais, use a cronologia clínica para distinguir compensação de distúrbio misto.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Aplicação de apoio para gasometria arterial de adultos não gestantes. Não use estas faixas como se fossem arteriais em amostra venosa, capilar, fetal/umbilical, pediátrica ou na gestação.",
          },
          {
            level: "info",
            message:
              "As regras de compensação variam nas bordas entre fontes. Esta versão usa intervalos do Merck para distúrbios respiratórios e 0,7 × (HCO3 - 24) + 40 ± 2 mmHg para alcalose metabólica; a ATS publica fatores pontuais diferentes.",
          },
          {
            level: "caution",
            message:
              "Este interpretador usa regras de compensação simples; não substitui nomogramas, Stewart/strong ion, co-oximetria ou avaliação de intoxicações quando relevantes.",
          },
        ],
      },
    },
  },
];
