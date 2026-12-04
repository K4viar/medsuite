import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { AdultBodySizeInput, AdultBodySizeResult } from "./schema";

export const fixtures: ClinicalFixture<AdultBodySizeInput, AdultBodySizeResult>[] = [
  {
    id: "adult-reference",
    label: "Adulto 70 kg e 170 cm",
    input: { ageYears: 45, heightCm: 170, weightKg: 70 },
    expected: {
      title: "IMC adulto",
      value: 24.2,
      unit: "kg/m²",
      tone: "success",
      bmi: 24.2,
      bmiCategory: "normal",
      bmiReference: "who-adult",
      bsaMostellerM2: 1.82,
      bsaDuBoisM2: 1.81,
      metrics: [
        { label: "Superfície corporal Mosteller", value: 1.82, unit: "m²" },
        { label: "Superfície corporal Du Bois", value: 1.81, unit: "m²" },
        { label: "Classificação IMC", value: "faixa usual adulta" },
        { label: "Referência IMC", value: "OMS/WHO (20–59 anos)" },
      ],
      interpretation: {
        severity: "none",
        summary: "IMC 24.2 kg/m²: faixa usual adulta.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use o IMC como triagem antropométrica; decisões clínicas exigem contexto, composição corporal e objetivo do cálculo.",
          "Não use a superfície corporal isoladamente para definir dose: confirme a fórmula e o arredondamento na bula ou no protocolo.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "IMC não mede composição corporal nem diagnostica adiposidade: atletas, edema/ascite, amputações, alterações importantes de hidratação e extremos corporais exigem avaliação específica.",
          },
          {
            level: "caution",
            message:
              "Mosteller e Du Bois são estimativas que podem divergir; quando uma bula ou protocolo exigir uma equação, use exatamente a fórmula indicada e não misture resultados.",
          },
          {
            level: "info",
            message:
              "Classificação OMS/WHO aplicada neste módulo a adultos de 20 a 59 anos; menores de 20 anos precisam de IMC por idade e sexo.",
          },
          {
            level: "info",
            message:
              "Gestação, doença aguda com mudança rápida de peso e medidas não aferidas por técnica padronizada podem tornar a estimativa inadequada; siga o protocolo populacional ou clínico específico.",
          },
        ],
      },
    },
  },
];
