import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { LilleInput, LilleResult } from "./schema";

export const fixtures: ClinicalFixture<LilleInput, LilleResult>[] = [
  {
    id: "lille-d7-reference-example",
    label: "Exemplo de referência no D7",
    description:
      "Entradas em unidades brasileiras equivalentes ao exemplo de verificação do manual Evidencio 2026.",
    input: {
      ageYears: 70,
      assessmentDay: 7,
      albuminGDl: 3,
      bilirubinDay0MgDl: 14.035087719298245,
      bilirubinFollowUpMgDl: 8.771929824561402,
      prothrombinTimeSeconds: 10,
      hasRenalInsufficiency: false,
    },
    expected: {
      title: "Modelo de Lille",
      value: 0.411,
      tone: "success",
      score: 0.411,
      assessmentDay: 7,
      responseCategory: "responder",
      metrics: [
        { label: "Categoria", value: "resposta provável (Lille bruto < 0,45)" },
        { label: "Δ bilirrubina D0–D7", value: 5.26, unit: "mg/dL" },
      ],
      breakdown: [
        { label: "Idade", value: "70 anos" },
        { label: "Albumina D0", value: "3 g/dL" },
        { label: "Bilirrubina D0", value: "14.035087719298245 mg/dL" },
        { label: "Bilirrubina D7", value: "8.771929824561402 mg/dL" },
        { label: "TP D0", value: "10 s" },
        { label: "Insuficiência renal no D0", value: "não" },
      ],
      interpretation: {
        severity: "low",
        summary: "Lille 0.411 no D7: resposta provável (Lille bruto < 0,45).",
        recommendationLevel: "consider",
        recommendations: [
          "Reavalie infecção, sangramento, função renal e demais contraindicações antes de manter o plano de corticoide com a equipe assistente.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A bilirrubina de seguimento deve corresponder ao D7 da corticoterapia, e não ao sétimo dia da internação.",
          },
          {
            level: "info",
            message:
              "O limite binário ≥ 0,45 segue Louvet; a Portaria GM/MS nº 8.041/2025 usa o mesmo limite no critério brasileiro de transplante, enquanto a redação resumida da ACG 2024 usa > 0,45 para suspender corticoide. O D4 é sustentado por Garcia-Saenz-de-Sicilia e pela ACG, não por uma validação temporal específica da Portaria.",
          },
          {
            level: "info",
            message:
              "O corte binário de 0,45 não deve ser confundido com 0,56, usado em outra estratificação para resposta nula.",
          },
        ],
      },
    },
  },
];
