import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { MasccInput, MasccResult } from "./schema";

export const fixtures: ClinicalFixture<MasccInput, MasccResult>[] = [
  {
    id: "low-risk-febrile-neutropenia",
    label: "Baixo risco MASCC",
    input: {
      ageYears: 45,
      burdenOfIllness: "none-or-mild",
      hasNoHypotension: true,
      hasNoCopd: true,
      hasSolidTumorOrNoPriorFungalInfection: true,
      hasNoDehydration: true,
      isOutpatientAtFeverOnset: true,
    },
    expected: {
      title: "MASCC",
      value: 26,
      unit: "pontos",
      tone: "success",
      score: 26,
      riskBand: "low-risk",
      isLowRisk: true,
      metrics: [{ label: "Ponto de corte de baixo risco", value: ">=21" }],
      breakdown: [
        {
          label: "Carga da neutropenia febril",
          value: "sem sintomas ou sintomas leves",
          points: 5,
        },
        { label: "Sem hipotensão (PAS >90 mmHg)", value: "sim", points: 5 },
        { label: "Sem DPOC", value: "sim", points: 4 },
        {
          label: "Tumor sólido ou neoplasia hematológica sem infecção fúngica prévia",
          value: "sim",
          points: 4,
        },
        { label: "Sem desidratação que requeira fluidos IV", value: "sim", points: 3 },
        { label: "Ambulatorial no início da febre", value: "sim", points: 3 },
        { label: "Idade <60 anos", value: "45 anos", points: 2 },
      ],
      interpretation: {
        severity: "low",
        summary: "MASCC 26/26: baixo risco de complicações graves na neutropenia febril.",
        recommendationLevel: "consider",
        recommendations: [
          "Escore >=21 apenas apoia a discussão de terapia oral/ambulatorial; não autoriza alta nem define o local do tratamento. Confirme estabilidade, foco, função orgânica, neutropenia esperada, microbiologia e suporte/retorno conforme protocolo local.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "MASCC não substitui avaliação de sepse, foco infeccioso, estabilidade hemodinâmica, função renal/hepática, expectativa de neutropenia profunda/prolongada ou acesso a retorno; >=21 não significa alta automática.",
          },
          {
            level: "caution",
            message:
              "Instabilidade, pneumonia, disfunção orgânica, leucemia aguda, infecção de cateter ou infecção grave de tecidos moles podem exigir manejo hospitalar mesmo com escore >=21.",
          },
        ],
      },
    },
  },
];
