import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { SaagInput, SaagResult } from "./schema";

export const fixtures: ClinicalFixture<SaagInput, SaagResult>[] = [
  {
    id: "high-gradient",
    label: "GASA de alto gradiente",
    input: { serumAlbuminGdl: 3.2, ascitesAlbuminGdl: 1.8 },
    expected: {
      title: "GASA",
      value: 1.4,
      unit: "g/dL",
      tone: "info",
      saagGdl: 1.4,
      portalHypertensionPattern: true,
      metrics: [{ label: "Padrão pelo ponto de corte", value: "alto gradiente" }],
      interpretation: {
        severity: "none",
        summary:
          "GASA 1.4 g/dL: gradiente alto (≥1,1 g/dL), sugere ascite associada à hipertensão portal.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Integre o gradiente com proteína total do líquido, citologia, cultura, contexto clínico e hipótese etiológica.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Calcule com albumina sérica e ascítica colhidas no mesmo período; coletas não pareadas podem distorcer o gradiente.",
          },
          {
            level: "info",
            message:
              "O GASA classifica o mecanismo da ascite, mas não determina sozinho a etiologia nem a gravidade do paciente.",
          },
        ],
      },
    },
  },
];
