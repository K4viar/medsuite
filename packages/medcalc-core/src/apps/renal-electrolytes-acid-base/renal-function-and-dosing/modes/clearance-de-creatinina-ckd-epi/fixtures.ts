import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { CkdEpiInput, CkdEpiResult } from "./schema";

export const fixtures: ClinicalFixture<CkdEpiInput, CkdEpiResult>[] = [
  {
    id: "adult-female-creatinine-one",
    label: "Mulher 50 anos, creatinina 1,0 mg/dL",
    input: {
      ageYears: 50,
      serumCreatinineMgDl: 1,
      sex: "female",
      isPregnant: false,
      hasUnstableCreatinine: false,
    },
    expected: {
      title: "eTFG CKD-EPI 2021",
      value: 68.6,
      unit: "mL/min/1,73 m²",
      tone: "info",
      egfrMlMin173m2: 68.6,
      gfrCategory: "G2",
      metrics: [{ label: "Categoria G por eTFG", value: "G2 se houver marcador de DRC" }],
      interpretation: {
        severity: "none",
        summary: "eTFG CKD-EPI 2021: 68.6 mL/min/1,73 m² (G2 se houver marcador de DRC).",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Classifique DRC com persistência por pelo menos 3 meses, albuminúria e contexto clínico, não por uma medida isolada.",
          "Se a estimativa estiver próxima de um ponto crítico de decisão, considere CKD-EPI creatinina-cistatina C ou TFG medida.",
          "Para tendências, compare resultados obtidos com a mesma equação.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Equação adulta baseada apenas em creatinina calibrada ao padrão IDMS; confirme a padronização e considere extremos de massa muscular ou dieta que podem reduzir a acurácia.",
          },
          {
            level: "caution",
            message:
              "Divergência vigente: o PCDT brasileiro de DRC (2024) ainda apresenta a CKD-EPI 2009; esta calculadora implementa a CKD-EPI 2021 sem raça, em linha com o KDIGO 2024. Os resultados não são intercambiáveis.",
          },
        ],
      },
    },
  },
];
