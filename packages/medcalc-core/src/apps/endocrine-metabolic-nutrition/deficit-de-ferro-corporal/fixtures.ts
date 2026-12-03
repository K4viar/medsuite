import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { IronDeficitInput, IronDeficitResult } from "./schema";

export const fixtures: ClinicalFixture<IronDeficitInput, IronDeficitResult>[] = [
  {
    id: "ganzoni-adult",
    label: "70 kg, Hb 10 para 15 g/dL",
    input: { weightKg: 70, currentHemoglobinGdl: 10, targetHemoglobinGdl: 15, ironStoresMg: 500 },
    expected: {
      title: "Déficit total estimado de ferro",
      value: 1340,
      unit: "mg",
      tone: "warning",
      totalIronDeficitMg: 1340,
      hemoglobinDeficitGdl: 5,
      metrics: [
        { label: "Peso usado", value: 70, unit: "kg" },
        { label: "Hemoglobina atual", value: 10, unit: "g/dL" },
        { label: "Hemoglobina alvo", value: 15, unit: "g/dL" },
        { label: "Déficit de hemoglobina", value: 5, unit: "g/dL" },
        { label: "Ferro para reposição das reservas", value: 500, unit: "mg" },
      ],
      breakdown: [
        { label: "Ferro para corrigir Hb (fator 2,4)", value: 840, unit: "mg" },
        { label: "Ferro para reposição das reservas", value: 500, unit: "mg" },
      ],
      interpretation: {
        severity: "none",
        summary: "Déficit corporal total estimado de ferro: 1340 mg.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Defina peso de referência e hemoglobina alvo conforme população e protocolo (na gestação, o PCDT brasileiro orienta peso pré-gestacional).",
          "Use o resultado apenas como estimativa aritmética; a reposição, a divisão em aplicações e a monitorização devem seguir o produto e o protocolo prescritos.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Este é um déficit corporal total estimado, não uma dose, volume ou esquema de infusão. Não administre o valor calculado sem selecionar um produto e conferir sua bula, limite por administração, intervalo e protocolo local.",
          },
          {
            level: "caution",
            message:
              "Confirme deficiência de ferro (por exemplo, ferritina e índice de saturação da transferrina [IST]) e a etiologia da anemia antes de tratar; descarte anemia não ferropriva, sobrecarga de ferro e hipersensibilidade. Ferro parenteral exige ambiente e monitorização apropriados.",
          },
        ],
      },
    },
  },
];
