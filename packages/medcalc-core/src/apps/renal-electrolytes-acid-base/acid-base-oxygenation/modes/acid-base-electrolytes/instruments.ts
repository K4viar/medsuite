import type { AcidBaseLaboratoryInput } from "./schema";

export const ACID_BASE_INSTRUMENTS = [
  {
    id: "sodium-katz",
    selection: "correctedSodiumKatz",
    name: "Sódio corrigido — Katz",
    fields: ["sodium", "glucose"],
    description: "Correção do sódio na hiperglicemia pelo fator de Katz.",
    tags: ["correção do sódio pela glicemia", "katz"],
  },
  {
    id: "sodium-hillier",
    selection: "correctedSodiumHillier",
    name: "Sódio corrigido — Hillier",
    fields: ["sodium", "glucose"],
    description: "Correção do sódio na hiperglicemia pelo fator de Hillier.",
    tags: ["correção do sódio pela glicemia", "hillier"],
  },
  {
    id: "serum-osmolality",
    selection: "serumOsmolality",
    name: "Osmolalidade sérica",
    fields: ["sodium", "glucose", "bun"],
    description: "Osmolalidade calculada com sódio, glicose e BUN.",
    tags: ["osmolaridade", "cálculo da osmolaridade"],
  },
  {
    id: "effective-osmolality",
    selection: "effectiveOsmolality",
    name: "Osmolalidade efetiva",
    fields: ["sodium", "glucose"],
    description: "Estimativa da tonicidade com sódio e glicose.",
    tags: ["tonicidade"],
  },
  {
    id: "anion-gap",
    selection: "anionGap",
    name: "Ânion gap",
    fields: ["sodium", "chloride", "bicarbonate"],
    description: "Ânion gap sem potássio.",
    tags: ["anion gap"],
  },
  {
    id: "corrected-anion-gap",
    selection: "albuminCorrectedAnionGap",
    name: "Ânion gap corrigido pela albumina",
    fields: ["sodium", "chloride", "bicarbonate", "albumin"],
    description: "Ânion gap corrigido pela albumina.",
    tags: ["ag corrigido"],
  },
  {
    id: "delta-ratio",
    selection: "deltaRatio",
    name: "Delta ratio",
    fields: ["sodium", "chloride", "bicarbonate", "albumin"],
    description: "Delta ratio na acidose metabólica com ânion gap elevado.",
    tags: ["delta ratio"],
  },
  {
    id: "delta-gap",
    selection: "deltaGap",
    name: "Delta gap",
    fields: ["sodium", "chloride", "bicarbonate", "albumin"],
    description: "Delta gap na acidose metabólica com ânion gap elevado.",
    tags: ["delta gap"],
  },
  {
    id: "corrected-calcium",
    selection: "albuminCorrectedCalcium",
    name: "Cálcio corrigido pela albumina",
    fields: ["totalCalcium", "albumin"],
    description: "Estimativa de cálcio total corrigido; não substitui cálcio ionizado.",
    tags: ["correção do cálcio pela albumina"],
  },
  {
    id: "free-water-deficit",
    selection: "freeWaterDeficit",
    name: "Déficit de água livre",
    fields: ["isAdult", "sodium", "weightKg", "totalBodyWater", "targetSodium"],
    description: "Estimativa do déficit de água livre em adultos com hipernatremia.",
    tags: ["déficit hídrico", "hipernatremia"],
  },
  {
    id: "fena",
    selection: "fractionalExcretionSodium",
    name: "FENa",
    fields: ["sodium", "serumCreatinine", "urineSodium", "urineCreatinine"],
    description: "Fração de excreção de sódio com amostras pareadas.",
    tags: ["fração de excreção de sódio"],
  },
  {
    id: "feurea",
    selection: "fractionalExcretionUrea",
    name: "FEUrea",
    fields: ["serumUrea", "serumCreatinine", "urineUrea", "urineCreatinine"],
    description: "Fração de excreção de ureia com amostras pareadas.",
    tags: ["fração de excreção de ureia"],
  },
  {
    id: "dka-2024",
    selection: "dka",
    name: "CAD — consenso internacional 2024",
    fields: [
      "isAdult",
      "glucose",
      "knownDiabetes",
      "betaHydroxybutyrate",
      "urineKetones",
      "ph",
      "bicarbonate",
    ],
    description:
      "Critérios de cetoacidose diabética em adultos pelo consenso internacional de 2024.",
    tags: ["cad", "dka", "cetoacidose diabética"],
  },
  {
    id: "hhs-2024",
    selection: "hhs",
    name: "EHH — consenso internacional 2024",
    fields: [
      "isAdult",
      "sodium",
      "glucose",
      "bun",
      "betaHydroxybutyrate",
      "urineKetones",
      "ph",
      "bicarbonate",
    ],
    description:
      "Critérios de estado hiperglicêmico hiperosmolar em adultos pelo consenso internacional de 2024.",
    tags: ["ehh", "hhs", "hiperosmolar"],
  },
] as const satisfies readonly {
  id: string;
  selection: string;
  name: string;
  fields: readonly (keyof AcidBaseLaboratoryInput)[];
  description: string;
  tags: readonly string[];
}[];
