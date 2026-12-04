import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { EstimatedBloodVolumeInput, EstimatedBloodVolumeResult } from "./schema";

export const fixtures: ClinicalFixture<EstimatedBloodVolumeInput, EstimatedBloodVolumeResult>[] = [
  {
    id: "adult-male-nadler",
    label: "Homem 170 cm e 70 kg",
    input: { ageYears: 40, heightCm: 170, weightKg: 70, sex: "male" },
    expected: {
      title: "Volemia estimada",
      value: 4660,
      unit: "mL",
      tone: "info",
      bloodVolumeMl: 4660,
      bloodVolumeL: 4.66,
      mlPerKg: 66.6,
      bodyMassIndex: 24.2,
      metrics: [
        { label: "Volemia", value: 4.66, unit: "L" },
        { label: "Volemia por peso", value: 66.6, unit: "mL/kg" },
        { label: "IMC para contexto", value: 24.2, unit: "kg/m²" },
      ],
      interpretation: {
        severity: "none",
        summary: "Volemia estimada por Nadler: 4660 mL (4.66 L); não é uma medição direta.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use apenas como estimativa adulta para apoiar o raciocínio; decisões transfusionais, de sangramento ou de reposição devem seguir avaliação clínica, monitorização e protocolo institucional.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A equação de Nadler foi derivada em 155 participantes de 17 a 90 anos considerados normais pelos autores, com volume medido por albumina marcada com I-131. Os coeficientes são apenas os ramos feminino e masculino do estudo original; não foi identificada recalibração brasileira nem ramo independente por raça, composição corporal ou identidade de gênero nas fontes consultadas.",
          },
          {
            level: "info",
            message:
              "O Ministério da Saúde usa uma regra simplificada de 70 mL/kg em cálculos específicos de hemocomponentes. Esse atalho e a equação de Nadler não são intercambiáveis; siga o protocolo do procedimento e não use nenhum deles isoladamente para indicar transfusão.",
          },
          {
            level: "caution",
            message:
              "Não use esta estimativa como medição de volemia ou como dose. Gestação, edema/ascite, desidratação, amputação, doença crítica, extremos de altura/peso e alterações importantes da composição corporal podem produzir erro clinicamente relevante.",
          },
        ],
      },
    },
  },
];
