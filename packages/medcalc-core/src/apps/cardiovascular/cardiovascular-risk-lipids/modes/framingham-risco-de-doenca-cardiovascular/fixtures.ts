import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { FraminghamInput, FraminghamResult } from "./schema";

export const intermediateRiskInput: FraminghamInput = {
  sex: "male",
  ageYears: 55,
  totalCholesterolMgDl: 213,
  hdlCholesterolMgDl: 50,
  systolicBpMmHg: 120,
  isTreatedForBloodPressure: false,
  isSmoker: false,
  hasDiabetes: false,
};

export const fixtures: ClinicalFixture<FraminghamInput, FraminghamResult>[] = [
  {
    id: "intermediate-framingham-risk",
    label: "Adulto com risco intermediário",
    input: intermediateRiskInput,
    expected: {
      title: "Framingham CVD",
      value: 10.2,
      unit: "%",
      tone: "warning",
      riskPercent: 10.2,
      riskBand: "intermediate",
      linearPredictor: 23.898,
      metrics: [{ label: "Risco cardiovascular em 10 anos", value: 10.2, unit: "%" }],
      breakdown: [
        { label: "Sexo", value: "masculino" },
        { label: "Idade", value: 55, unit: "anos" },
        { label: "Colesterol total", value: 213, unit: "mg/dL" },
        { label: "HDL", value: 50, unit: "mg/dL" },
        { label: "PAS", value: 120, unit: "mmHg" },
        { label: "Tratamento anti-hipertensivo", value: "não" },
        { label: "Tabagismo", value: "não" },
        { label: "Diabetes", value: "não" },
      ],
      interpretation: {
        severity: "moderate",
        summary:
          "Risco Framingham 2008 de doença cardiovascular geral em 10 anos: 10.2%. Faixa histórica de exibição: intermediário.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Para decisões preventivas atuais, recalcule o risco com a ferramenta indicada pela diretriz aplicável; não use esta faixa histórica como indicação isolada de terapia hipolipemiante.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O modelo estima doença cardiovascular geral e inclui angina, insuficiência cardíaca, doença arterial periférica e eventos cerebrovasculares. Seu percentual não é intercambiável com risco aterosclerótico pelo PREVENT-ASCVD.",
          },
          {
            level: "info",
            message:
              "A SBC 2025 prioriza PREVENT e usa <5%, 5 a <20% e ≥20% antes de agravantes; a ACC/AHA 2026 usa PREVENT-ASCVD com <3%, 3 a <5%, 5 a <10% e ≥10%. Nenhum desses cortes deve ser aplicado ao percentual Framingham mostrado aqui.",
          },
        ],
      },
    },
  },
];
