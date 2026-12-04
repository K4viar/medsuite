import type { RevisedGenevaInput } from "./schema";

export const stableAdult = {
  ageYears: 65,
  heartRateBpm: 74,
  hemodynamicallyUnstable: false,
  previousVte: false,
  surgeryOrFracture: false,
  activeCancer: false,
  unilateralLegPain: false,
  hemoptysis: false,
  deepVeinPainAndEdema: false,
} satisfies Omit<RevisedGenevaInput, "variant">;

// Le Gal 2006 and Klok 2008, with the final heart-rate weights as published in ESC 2019 Table 5.
export const criteriaCases = [
  ["idade abaixo de 65", { ageYears: 64 }, 0, 0],
  ["idade de 65", { ageYears: 65 }, 0, 0],
  ["idade acima de 65", { ageYears: 66 }, 1, 1],
  ["FC abaixo de 75", { heartRateBpm: 74 }, 0, 0],
  ["FC de 75", { heartRateBpm: 75 }, 3, 1],
  ["FC acima de 75", { heartRateBpm: 76 }, 3, 1],
  ["FC abaixo de 95", { heartRateBpm: 94 }, 3, 1],
  ["FC de 95", { heartRateBpm: 95 }, 5, 2],
  ["FC acima de 95", { heartRateBpm: 96 }, 5, 2],
  [
    "todos os critérios",
    {
      ageYears: 66,
      heartRateBpm: 95,
      previousVte: true,
      surgeryOrFracture: true,
      activeCancer: true,
      unilateralLegPain: true,
      hemoptysis: true,
      deepVeinPainAndEdema: true,
    },
    22,
    9,
  ],
] satisfies [string, Partial<Omit<RevisedGenevaInput, "variant">>, number, number][];

export const revisedCases = [
  [{ heartRateBpm: 75 }, 3, "revised-low", "revised-unlikely"],
  [{ deepVeinPainAndEdema: true }, 4, "revised-intermediate", "revised-unlikely"],
  [{ heartRateBpm: 95 }, 5, "revised-intermediate", "revised-unlikely"],
  [{ heartRateBpm: 95, ageYears: 66 }, 6, "revised-intermediate", "revised-likely"],
  [{ heartRateBpm: 95, surgeryOrFracture: true }, 7, "revised-intermediate", "revised-likely"],
  [
    { heartRateBpm: 75, deepVeinPainAndEdema: true, previousVte: true },
    10,
    "revised-intermediate",
    "revised-likely",
  ],
  [
    { heartRateBpm: 95, deepVeinPainAndEdema: true, surgeryOrFracture: true },
    11,
    "revised-high",
    "revised-likely",
  ],
  [
    { heartRateBpm: 95, ageYears: 66, previousVte: true, unilateralLegPain: true },
    12,
    "revised-high",
    "revised-likely",
  ],
] satisfies [Partial<RevisedGenevaInput>, number, string, string][];

const mid = { heartRateBpm: 95, ageYears: 66, previousVte: true };

export const simplifiedCases = [
  [{ heartRateBpm: 75 }, 1, "simplified-low", "simplified-unlikely"],
  [{ heartRateBpm: 95 }, 2, "simplified-intermediate", "simplified-unlikely"],
  [{ heartRateBpm: 95, ageYears: 66 }, 3, "simplified-intermediate", "simplified-likely"],
  [mid, 4, "simplified-intermediate", "simplified-likely"],
  [{ ...mid, unilateralLegPain: true }, 5, "simplified-high", "simplified-likely"],
  [
    { ...mid, unilateralLegPain: true, hemoptysis: true },
    6,
    "simplified-high",
    "simplified-likely",
  ],
] satisfies [Partial<RevisedGenevaInput>, number, string, string][];
