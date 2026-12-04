import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { BarthelIndexInput, barthelIndexResultSchema } from "./schema";

type Expected = Pick<typeof barthelIndexResultSchema.Type, "dependencyBand" | "score">;

const baseline = {
  feeding: 10,
  transfer: 15,
  grooming: 5,
  toilet: 10,
  bathing: 5,
  mobility: 15,
  stairs: 10,
  dressing: 10,
  bowel: 10,
  bladder: 10,
} satisfies BarthelIndexInput;

// Mahoney & Barthel 1965, Barthel Index e Definition and Discussion of Scoring. Descritores de apresentação do MedCalc.
export const fixtures = [
  {
    id: "Nenhum ponto",
    label: "Nenhum ponto",
    input: {
      ...baseline,
      feeding: 0,
      transfer: 0,
      grooming: 0,
      toilet: 0,
      bathing: 0,
      mobility: 0,
      stairs: 0,
      dressing: 0,
      bowel: 0,
      bladder: 0,
    },
    expected: { score: 0, dependencyBand: "no-points" },
  },
  {
    id: "Apenas higiene pessoal independente",
    label: "Apenas higiene pessoal independente",
    input: {
      ...baseline,
      feeding: 0,
      transfer: 0,
      toilet: 0,
      bathing: 0,
      mobility: 0,
      stairs: 0,
      dressing: 0,
      bowel: 0,
      bladder: 0,
    },
    expected: { score: 5, dependencyBand: "assistance" },
  },
  {
    id: "Apenas banho e higiene pessoal independentes",
    label: "Apenas banho e higiene pessoal independentes",
    input: {
      ...baseline,
      feeding: 0,
      transfer: 0,
      toilet: 0,
      mobility: 0,
      stairs: 0,
      dressing: 0,
      bowel: 0,
      bladder: 0,
    },
    expected: { score: 10, dependencyBand: "assistance" },
  },
  {
    id: "Cadeira de rodas independente",
    label: "Cadeira de rodas independente",
    input: { ...baseline, mobility: 5 },
    expected: { score: 90, dependencyBand: "assistance" },
  },
  {
    id: "Marcha com ajuda",
    label: "Marcha com ajuda",
    input: { ...baseline, mobility: 10 },
    expected: { score: 95, dependencyBand: "assistance" },
  },
  {
    id: "Marcha independente em 50 jardas",
    label: "Marcha independente em 50 jardas",
    input: baseline,
    expected: { score: 100, dependencyBand: "independent" },
  },
] satisfies ClinicalFixture<BarthelIndexInput, Expected>[];
