import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { NafldFibrosisInput, NafldFibrosisResult } from "./schema";

export const fixtures: ClinicalFixture<NafldFibrosisInput, NafldFibrosisResult>[] = [
  {
    id: "high-nafld-fibrosis-score-with-limitations",
    label: "NFS alto em perfil de acurácia limitada",
    input: {
      hasCompatibleMasldContext: true,
      ageYears: 55,
      bmiKgM2: 32,
      glycemicStatus: "type2-diabetes",
      astUL: 70,
      altUL: 50,
      platelets10e9L: 150,
      albuminGdl: 3.2,
    },
    expected: {
      title: "NAFLD Fibrosis Score (NFS)",
      value: 1.822,
      tone: "danger",
      score: 1.822,
      riskBand: "high",
      isAccuracyLimited: true,
      metrics: [
        { label: "Categoria original", value: "alta probabilidade de fibrose avançada (>0,676)" },
        { label: "Acurácia neste perfil", value: "limitada" },
      ],
      breakdown: [
        { label: "Idade", value: 55, unit: "anos" },
        { label: "IMC", value: 32, unit: "kg/m²" },
        { label: "Estado glicêmico", value: "diabetes tipo 2" },
        { label: "AST/ALT", value: 1.4 },
        { label: "Plaquetas", value: 150, unit: "× 10⁹/L" },
        { label: "Albumina", value: 3.2, unit: "g/dL" },
      ],
      interpretation: {
        severity: "high",
        summary: "NFS 1.822: alta probabilidade de fibrose avançada (>0,676).",
        recommendationLevel: "recommend",
        recommendations: [
          "Não confirme nem exclua fibrose avançada com o NFS isolado; aplique a via atual com FIB-4 e elastografia ou outro teste de segunda linha quando indicado.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "“NAFLD Fibrosis Score” é o nome histórico do instrumento. A nomenclatura atual é MASLD/DHEM e MASH substitui NASH; o NFS não diagnostica MASH.",
          },
          {
            level: "caution",
            message:
              "O NFS foi derivado em adultos com NAFLD confirmada por biópsia. A EASL 2024 mantém a fórmula como teste disponível, mas recomenda um escore estabelecido como FIB-4 na primeira etapa.",
          },
          {
            level: "caution",
            message:
              "Não interprete o NFS durante doença aguda ou antes da recuperação clínica: AST, ALT, plaquetas e albumina podem variar transitoriamente; repita o escore em estabilidade.",
          },
          {
            level: "caution",
            message:
              "A AASLD considera o NFS pouco acurado em pessoas com obesidade (IMC ≥30 kg/m²); não use a categoria isoladamente.",
          },
          {
            level: "caution",
            message:
              "A AASLD considera o NFS pouco acurado em diabetes tipo 2; prefira a via contemporânea baseada em FIB-4 e avaliação secundária.",
          },
          {
            level: "info",
            message:
              "Para pré-diabetes ou DM2, a SBD 2025 recomenda rastrear fibrose avançada com FIB-4 e realizar elastografia transitória quando FIB-4 ≥1,3.",
          },
        ],
      },
    },
  },
];
