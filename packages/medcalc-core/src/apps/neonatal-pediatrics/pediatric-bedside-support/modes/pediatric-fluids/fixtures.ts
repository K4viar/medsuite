import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { PediatricFluidsInput, PediatricFluidsResult } from "./schema";

export const fixtures: ClinicalFixture<PediatricFluidsInput, PediatricFluidsResult>[] = [
  {
    id: "ten-kg-maintenance",
    label: "10 kg child",
    input: { ageMonths: 24, weightKg: 10, dehydrationPercent: 5, highRiskContext: false },
    expected: {
      hourlyMaintenanceMl: 40,
      dailyMaintenanceMl: 1000,
      bolusMl: null,
      fluidDeficitMl: 500,
      maintenanceSegments: ["10 kg iniciais"],
      interpretation: {
        severity: "none",
        summary: "Estimativas brutas: 4-2-1 de 40 mL/h e Holliday-Segar de 1000 mL/24 h.",
        recommendationLevel: "none",
        recommendations: [
          "Bolus não calculado; manutenção não implica indicação de expansão volêmica.",
          "Déficit estimado: 500 mL antes de ajustar por manutenção, perdas e plano de reposição.",
          "Quando manutenção intravenosa estiver indicada na população coberta, a SBP 2025 prioriza solução isotônica com glicose; potássio depende de função renal, diurese e nível sérico.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Os valores são estimativas brutas, não uma prescrição. Confirme peso atual ou seco, via, outros aportes, perdas, balanço, glicemia, eletrólitos e solução antes de definir volume e velocidade.",
          },
          {
            level: "caution",
            message:
              "A regra horária 4-2-1 é um atalho aproximado e não corresponde exatamente ao Holliday-Segar diário dividido por 24; interprete os dois resultados separadamente.",
          },
          {
            level: "caution",
            message:
              "Não use este fluxo em menores de 1 mês. Choque, cetoacidose diabética, cardiopatia, doença renal ou hepática, desnutrição, distúrbios do sódio, neurocirurgia e queimaduras exigem protocolos específicos.",
          },
        ],
      },
    },
  },
];
