import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { CageInput, CageResult } from "./schema";

export const fixtures: ClinicalFixture<CageInput, CageResult>[] = [
  {
    id: "positive-screen",
    label: "Dois itens positivos",
    input: { cutDown: true, annoyed: false, guilty: true, eyeOpener: false },
    expected: {
      title: "CAGE",
      value: 2,
      unit: "pontos",
      tone: "warning",
      score: 2,
      isPositiveScreen: true,
      breakdown: [
        { label: "C — reduzir o consumo", value: "sim", points: 1 },
        { label: "A — irritação com comentários", value: "não", points: 0 },
        { label: "G — culpa", value: "sim", points: 1 },
        { label: "E — beber pela manhã para se sentir melhor", value: "não", points: 0 },
      ],
      interpretation: {
        severity: "low",
        summary: "CAGE positivo (≥2/4); sugere avaliação clínica e não estabelece diagnóstico.",
        recommendationLevel: "consider",
        recommendations: [
          "Avalie padrão de consumo, consequências, risco de abstinência e critérios diagnósticos com entrevista clínica estruturada; não diagnostique pelo escore isolado.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O CAGE é um rastreio baseado em autorrelato: não quantifica consumo atual, não mede gravidade e não estima sozinho o risco de abstinência.",
          },
          {
            level: "caution",
            message:
              "No Brasil, o corte convencional ≥2 foi validado em 68 homens com dependência e 46 sem dependência internados em hospital psiquiátrico (sensibilidade 88%, especificidade 83%); em 747 internados em enfermaria clínica, ≥1 teve melhor desempenho (sensibilidade 93,8%, especificidade 85,5%). O corte deve seguir a população e o protocolo local.",
          },
        ],
      },
    },
  },
];
