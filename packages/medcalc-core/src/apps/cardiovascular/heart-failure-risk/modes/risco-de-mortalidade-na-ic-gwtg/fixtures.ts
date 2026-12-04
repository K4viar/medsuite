import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { GwtgHfInput, GwtgHfResult } from "./schema";

export const fixtures: ClinicalFixture<GwtgHfInput, GwtgHfResult>[] = [
  {
    id: "intermediate-high-risk-heart-failure-admission",
    label: "IC internada com hipotensão relativa e BUN elevado",
    input: {
      ageYears: 75,
      systolicBpMmHg: 100,
      bloodUreaNitrogenMgDl: 40,
      heartRateBpm: 95,
      sodiumMEqL: 135,
      hasCopd: true,
      isBlackRace: false,
    },
    expected: {
      title: "GWTG-HF",
      value: 55,
      unit: "pontos",
      tone: "warning",
      score: 55,
      mortalityRiskText: ">5-10%",
      metrics: [{ label: "Mortalidade intra-hospitalar (faixa original)", value: ">5-10%" }],
      breakdown: [
        { label: "Idade", value: 75, unit: "anos", points: 16 },
        { label: "Pressão sistólica", value: 100, unit: "mmHg", points: 19 },
        { label: "BUN", value: 40, unit: "mg/dL", points: 8 },
        { label: "Frequência cardíaca", value: 95, unit: "bpm", points: 5 },
        { label: "Sódio", value: 135, unit: "mEq/L", points: 2 },
        { label: "DPOC", value: "sim", points: 2 },
        { label: "Raça não negra (modelo original)", value: "sim", points: 3 },
      ],
      interpretation: {
        severity: "high",
        summary: "GWTG-HF 55: faixa original de mortalidade intra-hospitalar >5-10%.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use para estratificação prognóstica de internação por insuficiência cardíaca junto com julgamento clínico e trajetória do paciente.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Em uma coorte multicêntrica brasileira publicada em 2025, o GWTG-HF teve discriminação limitada e superestimou a mortalidade. O PCDT brasileiro de ICFEr não usa o GWTG-HF para definir terapia.",
          },
          {
            level: "caution",
            message:
              "A fórmula original inclui raça negra versus não negra. Use apenas autodeclaração, não interprete raça como fator biológico e nunca use este item para restringir cuidado ou tratamento.",
          },
          {
            level: "info",
            message:
              "Esta versão usa as pontuações etárias do pôster AHA 2006. Em 30–39, 70–79 e ≥110 anos, o pôster atribui 5, 16 e 27 pontos; a publicação de Peterson atribui 6, 17 e 28. A inclusão do sódio 130 mEq/L segue a tabela de Nagai.",
          },
        ],
      },
    },
  },
];
