import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { CorticosteroidConversionInput, CorticosteroidConversionResult } from "./schema";

export const fixtures: ClinicalFixture<
  CorticosteroidConversionInput,
  CorticosteroidConversionResult
>[] = [
  {
    id: "hydrocortisone-to-prednisone",
    label: "20 mg hidrocortisona para prednisona",
    input: { fromSteroid: "hydrocortisone", toSteroid: "prednisone", doseMg: 20 },
    expected: {
      title: "Dose equivalente",
      value: "5",
      unit: "mg",
      tone: "info",
      prednisoneEquivalentMg: 5,
      convertedDoseMg: 5,
      metrics: [
        { label: "Origem", value: "20 mg de Hidrocortisona" },
        { label: "Equivalente em prednisona", value: "5", unit: "mg" },
        { label: "Destino", value: "Prednisona" },
      ],
      interpretation: {
        severity: "none",
        summary: "20 mg de Hidrocortisona ≈ 5 mg de Prednisona.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use somente como apoio educativo; ajuste dose, via, duração e redução gradual conforme indicação, potência mineralocorticoide e risco de supressão adrenal.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Equivalências de glicocorticoides são aproximadas e não substituem julgamento clínico em pulsoterapia, choque, insuficiência adrenal ou dose pediátrica por peso.",
          },
          {
            level: "caution",
            message:
              "A tabela é anti-inflamatória para administração oral/IV; não aplique automaticamente a formulações IM, intra-articulares, epidurais, inaladas ou tópicas, nem a ésteres de depósito. Prednisona pode exigir ativação hepática.",
          },
          {
            level: "caution",
            message:
              "Divergência entre tabelas: a fonte brasileira e as bulas implementadas usam dexametasona e betametasona 0,75 mg para prednisona 5 mg; algumas tabelas internacionais publicam 0,8 mg ou betametasona 0,6 mg. Não misture os valores no mesmo cálculo.",
          },
        ],
      },
    },
  },
];
