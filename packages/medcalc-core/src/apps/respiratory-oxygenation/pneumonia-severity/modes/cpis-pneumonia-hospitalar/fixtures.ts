import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { CpisInput, CpisResult } from "./schema";

export const cpisBaseInput: CpisInput = {
  isAdult: true,
  isMechanicallyVentilated: true,
  hasSuspectedVapAfter48Hours: true,
  temperature: "normal",
  leukocytes: "normal",
  trachealSecretions: "rare",
  radiograph: "no-infiltrate",
  culture: "none-or-mild",
  oxygenation: "pf-over-240-or-ards",
};

export const fixtures: ClinicalFixture<CpisInput, CpisResult>[] = [
  {
    id: "above-classic-cutoff-cpis",
    label: "CPIS acima do ponto de corte",
    input: {
      isAdult: true,
      isMechanicallyVentilated: true,
      hasSuspectedVapAfter48Hours: true,
      temperature: "extreme",
      leukocytes: "abnormal-with-bands",
      trachealSecretions: "abundant-purulent",
      radiograph: "localized",
      culture: "none-or-mild",
      oxygenation: "pf-over-240-or-ards",
    },
    expected: {
      title: "CPIS",
      value: 8,
      unit: "pontos",
      tone: "warning",
      score: 8,
      likelihood: "above-classic-cutoff",
      metrics: [{ label: "Ponto de corte clássico", value: ">6" }],
      breakdown: [
        { label: "Temperatura", value: "extreme", points: 2 },
        { label: "Leucócitos", value: "abnormal-with-bands", points: 2 },
        { label: "Secreções traqueais", value: "abundant-purulent", points: 2 },
        { label: "Radiografia", value: "localized", points: 2 },
        { label: "Cultura", value: "none-or-mild", points: 0 },
        { label: "Oxigenação", value: "pf-over-240-or-ards", points: 0 },
      ],
      interpretation: {
        severity: "moderate",
        summary:
          "CPIS 8/12: acima do ponto de corte clássico para suspeita de pneumonia associada à ventilação.",
        recommendationLevel: "consider",
        recommendations: [
          "Se o serviço ainda registrar CPIS, interprete-o apenas como dado complementar e conduza a suspeita de PAV por critérios clínicos, imagem, microbiologia e protocolo institucional.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A ATS/IDSA prefere critérios clínicos ao CPIS para decidir o início de antibiótico e recomenda não usar CPIS para orientar sua suspensão.",
          },
          {
            level: "info",
            message:
              "CPIS não confirma nem exclui PAV e não substitui os critérios nacionais de vigilância e notificação da Anvisa.",
          },
        ],
      },
    },
  },
];
