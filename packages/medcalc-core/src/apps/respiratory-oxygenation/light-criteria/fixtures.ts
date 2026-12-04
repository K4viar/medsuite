import type { LightCriteriaInput } from "./schema";

// BTS 2023 Table 1 and Bielsa 2012 abstract, Results.
const paired = {
  serumProteinGdl: 6,
  pleuralProteinGdl: 3,
  serumLdhUL: 300,
  pleuralLdhUL: 179,
  serumLdhUlnUL: 270,
} satisfies LightCriteriaInput;

const cardiac = { ...paired, suspectedHeartFailure: true, diuretics: true, pleuralLdhUL: 181 };

export const btsCases = [
  ["proteína abaixo", { ...paired, pleuralProteinGdl: 2.99 }, "transudate"],
  ["proteína no corte", paired, "transudate"],
  ["proteína acima", { ...paired, pleuralProteinGdl: 3.01 }, "exudate"],
  ["razão LDH abaixo", { ...paired, serumLdhUlnUL: 400 }, "transudate"],
  ["razão LDH no corte", { ...paired, pleuralLdhUL: 180, serumLdhUlnUL: 400 }, "transudate"],
  ["razão LDH acima", { ...paired, pleuralLdhUL: 181, serumLdhUlnUL: 400 }, "exudate"],
  ["LDH/LSN abaixo", { ...paired, serumLdhUL: 400 }, "transudate"],
  ["LDH/LSN no corte", { ...paired, serumLdhUL: 400, pleuralLdhUL: 180 }, "transudate"],
  ["LDH/LSN acima", { ...paired, serumLdhUL: 400, pleuralLdhUL: 181 }, "exudate"],
  ["positivo com LDH ausente", { pleuralProteinGdl: 3.01, serumProteinGdl: 6 }, "exudate"],
  [
    "um negativo e dois não avaliados",
    { pleuralProteinGdl: 3, serumProteinGdl: 6 },
    "indeterminate",
  ],
] satisfies [string, LightCriteriaInput, string][];

export const albuminCases = [
  [{ ...cardiac, serumAlbuminGdl: 3.4, pleuralAlbuminGdl: 2.21 }, false],
  [{ ...cardiac, serumAlbuminGdl: 3.4, pleuralAlbuminGdl: 2.2 }, false],
  [{ ...cardiac, serumAlbuminGdl: 3.4, pleuralAlbuminGdl: 2.1 }, true],
  [{ ...cardiac, serumAlbuminGdl: 3.4 }, null],
] satisfies [LightCriteriaInput, boolean | null][];

export const proteinCases = [
  [{ ...cardiac, pleuralProteinGdl: 2.91 }, false],
  [{ ...cardiac, pleuralProteinGdl: 2.9 }, false],
  [{ ...cardiac, pleuralProteinGdl: 2.89 }, true],
  [{ ...cardiac, serumProteinGdl: undefined }, null],
] satisfies [LightCriteriaInput, boolean | null][];
