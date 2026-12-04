import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { TransferrinSaturationInput, TransferrinSaturationResult } from "./schema";

export const fixtures: ClinicalFixture<TransferrinSaturationInput, TransferrinSaturationResult>[] =
  [
    {
      id: "usual-iron-panel",
      label: "Painel de ferro com IST usual",
      input: { serumIronUgDl: 90, tibcUgDl: 300 },
      expected: {
        title: "Índice de saturação de transferrina",
        value: 30,
        unit: "%",
        tone: "success",
        transferrinSaturationPercent: 30,
        metrics: [{ label: "Classificação prática", value: "faixa usual" }],
        interpretation: {
          severity: "none",
          summary: "IST 30%: faixa usual.",
          recommendationLevel: "not-applicable",
          recommendations: [],
          warnings: [
            {
              level: "info",
              message:
                "Os cortes não são universais: <16% é um corte geral de rastreio de deficiência; 20% é usado sobretudo com inflamação/DRC; ≥45% é um corte de rastreio de sobrecarga em contextos de suspeita. O IST isolado não diagnostica deficiência, DRC ou sobrecarga.",
            },
            {
              level: "info",
              message:
                "Na DRC, a leitura exige ferritina, estágio e modalidade de diálise; as decisões do KDIGO 2026 e do PCDT brasileiro não são aplicadas por este cálculo.",
            },
            {
              level: "info",
              message:
                "O cálculo presume ferro sérico e capacidade total de ligação do ferro nas mesmas unidades laboratoriais; variação diurna, alimentação, ferro recente e transfusão podem alterar a amostra.",
            },
          ],
        },
      },
    },
  ];
