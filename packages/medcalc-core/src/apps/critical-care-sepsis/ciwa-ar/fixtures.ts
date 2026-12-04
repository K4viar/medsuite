import type { CiwaArInput } from "./schema";

// Sullivan 1989 item scores, classified by ASAM 2020 Table 1.
export const assessable = {
  nausea: 0,
  tremor: 0,
  sweating: 0,
  anxiety: 0,
  agitation: 0,
  tactile: 0,
  auditory: 0,
  visual: 0,
  headache: 0,
  orientation: 0,
  canCommunicate: true,
  delirium: false,
  seizure: false,
  newHallucinations: false,
} satisfies CiwaArInput;

export const asamCases = [
  [assessable, 0, "mild"],
  [{ ...assessable, nausea: 4, tremor: 4 }, 8, "mild"],
  [{ ...assessable, nausea: 4, tremor: 4, sweating: 1 }, 9, "mild"],
  [{ ...assessable, nausea: 4, tremor: 4, sweating: 2 }, 10, "moderate"],
  [{ ...assessable, nausea: 4, tremor: 4, sweating: 3 }, 11, "moderate"],
  [{ ...assessable, nausea: 7, tremor: 7, sweating: 3 }, 17, "moderate"],
  [{ ...assessable, nausea: 7, tremor: 7, sweating: 4 }, 18, "moderate"],
  [{ ...assessable, nausea: 7, tremor: 7, sweating: 5, seizure: true }, 19, "severe"],
  [{ ...assessable, nausea: 7, tremor: 7, sweating: 6 }, 20, "severe"],
  [
    {
      ...assessable,
      nausea: 7,
      tremor: 7,
      sweating: 7,
      anxiety: 7,
      agitation: 7,
      tactile: 7,
      auditory: 7,
      visual: 7,
      headache: 7,
      orientation: 4,
    },
    67,
    "severe",
  ],
] satisfies [CiwaArInput, number, string][];
