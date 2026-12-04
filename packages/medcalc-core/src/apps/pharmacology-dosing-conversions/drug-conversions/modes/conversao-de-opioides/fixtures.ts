import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { OpioidConversionInput, OpioidConversionResult } from "./schema";

export const fixtures: ClinicalFixture<OpioidConversionInput, OpioidConversionResult>[] = [
  {
    id: "oxycodone-to-morphine-mme",
    label: "Oxicodona 20 mg/dia para MME",
    input: { fromOpioid: "oxycodone", dailyDose: 20 },
    expected: {
      title: "MME estimado",
      value: "30",
      unit: "MME/dia",
      tone: "info",
      mmePerDay: 30,
      metrics: [
        { label: "Regime informado", value: "20 mg/dia de Oxicodona" },
        { label: "Fator CDC", value: 1.5 },
        { label: "Exposição estimada", value: "30", unit: "MME/dia" },
      ],
      interpretation: {
        severity: "none",
        summary: "20 mg/dia de Oxicodona corresponde a 30 MME/dia.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Some a exposição de todas as prescrições opioides do paciente; este resultado representa somente o regime informado.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O risco de overdose aumenta progressivamente com a dose e não existe um limiar de MME abaixo do qual o risco seja eliminado.",
          },
          {
            level: "caution",
            message:
              "Os fatores CDC usam mg/dia para os opioides listados e mcg/h somente para fentanil transdérmico; não aplique automaticamente a vias parenterais, neuraxiais, bucal/nasal ou formulações de depósito.",
          },
          {
            level: "caution",
            message:
              "O escopo CDC é dor em adultos ≥18 anos no ambulatório; não aplique automaticamente a crianças/adolescentes, dor oncológica, doença falciforme, cuidados paliativos/fim de vida, transtorno por uso de opioides ou buprenorfina.",
          },
          {
            level: "danger",
            message:
              "MME estima exposição e não deve ser invertido para definir a dose de outro opioide; rotação exige avaliação clínica e redução por tolerância cruzada incompleta.",
          },
          {
            level: "caution",
            message:
              "Divergência brasileira: protocolos institucionais podem usar equivalências específicas por via e indicação, diferentes dos fatores MME ambulatoriais do CDC. Esta calculadora implementa somente a tabela CDC 2022 e não mistura esses caminhos.",
          },
        ],
      },
    },
  },
];
