import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { NyhaInput, NyhaResult } from "./schema";

export const fixtures: ClinicalFixture<NyhaInput, NyhaResult>[] = [
  {
    id: "nyha-iii",
    label: "NYHA III",
    input: { functionalClass: "III" },
    expected: {
      title: "NYHA",
      value: "Classe III",
      tone: "warning",
      functionalClass: "III",
      classNumber: 3,
      metrics: [{ label: "Classe funcional", value: 3 }],
      interpretation: {
        severity: "moderate",
        summary:
          "Importante limitação: confortável em repouso, com sintomas em atividades menos intensas que as habituais.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Reavalie a classe ao longo do tempo e combine-a com congestão, fração de ejeção, comorbidades e trajetória clínica.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A NYHA é subjetiva, descreve o estado funcional atual e não confirma o diagnóstico nem substitui os estágios A–D da insuficiência cardíaca.",
          },
          {
            level: "caution",
            message:
              "No PCDT brasileiro de 2024, NYHA III–IV persistente apesar de tratamento otimizado é motivo para avaliação especializada.",
          },
          {
            level: "danger",
            message:
              "Síncope, hipoperfusão ou piora recente dos sintomas acompanhada de sinais de congestão exigem avaliação em serviço de emergência, independentemente da classe.",
          },
        ],
      },
    },
  },
];
