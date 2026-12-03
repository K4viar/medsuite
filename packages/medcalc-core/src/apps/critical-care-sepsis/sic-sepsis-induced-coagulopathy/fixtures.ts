import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { SicInput, SicResult } from "./schema";

export const fixtures: ClinicalFixture<SicInput, SicResult>[] = [
  {
    id: "sic-positive",
    label: "Sepse com coagulopatia induzida",
    input: { plateletCount10e9L: 82, inr: 1.6, sofaScore: 5 },
    expected: {
      title: "SIC",
      value: 6,
      unit: "pontos",
      tone: "danger",
      score: 6,
      coagulationSubscore: 4,
      isSic: true,
      metrics: [
        { label: "Coagulação", value: 4 },
        { label: "Classificação", value: "compatível com SIC" },
      ],
      breakdown: [
        { label: "Plaquetas", value: "82 x10^9/L", points: 2 },
        { label: "PT-INR", value: 1.6, points: 2 },
        { label: "SOFA 4 itens", value: 5, points: 2 },
      ],
      interpretation: {
        severity: "high",
        summary:
          "SIC presente pelo escore: prossiga para a avaliação de DIC manifesta pelo escore ISTH.",
        recommendationLevel: "recommend",
        recommendations: [
          "Avalie DIC manifesta pelo escore ISTH com plaquetas, marcador relacionado à fibrina (D-dímero ou FDP), prolongamento do PT e fibrinogênio.",
          "Repita a avaliação diariamente enquanto persistirem sepse e risco de progressão da coagulopatia.",
          "Correlacione com tendência laboratorial, sangramento, trombose e protocolo institucional.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Use este critério apenas em adultos com sepse. A coorte original excluiu menores de 18 anos e não valida o escore para uso pediátrico.",
          },
          {
            level: "caution",
            message:
              "O SOFA informado deve somar apenas os componentes respiratório, cardiovascular, hepático e renal; não inclua coagulação nem neurologia.",
          },
          {
            level: "caution",
            message:
              "Cirrose ou disfunção hepática grave, trombocitopenia induzida por heparina e microangiopatia trombótica podem simular SIC; investigue causas alternativas ou concomitantes.",
          },
          {
            level: "caution",
            message:
              "O escore SIC identifica coagulopatia precoce e não estabelece, isoladamente, indicação de anticoagulante específico. Diretrizes japonesas admitem terapias dirigidas à DIC, enquanto a eficácia dessa estratégia permanece não estabelecida internacionalmente.",
          },
        ],
      },
    },
  },
];
