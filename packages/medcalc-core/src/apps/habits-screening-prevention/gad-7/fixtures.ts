import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { Gad7Input, gad7ResultSchema } from "./schema";

type Expected = Pick<
  typeof gad7ResultSchema.Type,
  "score" | "severityBand" | "suggestsFurtherEvaluation"
>;

const baseline = {
  anxiety: 0,
  controlWorry: 0,
  excessiveWorry: 0,
  relaxation: 0,
  restlessness: 0,
  irritability: 0,
  fear: 0,
} satisfies Gad7Input;

// Spitzer 2006, Figura 1, Tabela 2 e Comment.
export const fixtures = [
  {
    id: "0 pontos",
    label: "0 pontos",
    input: baseline,
    expected: { score: 0, severityBand: "minimal", suggestsFurtherEvaluation: false },
  },
  {
    id: "4 pontos",
    label: "4 pontos",
    input: { ...baseline, anxiety: 3, controlWorry: 1 },
    expected: { score: 4, severityBand: "minimal", suggestsFurtherEvaluation: false },
  },
  {
    id: "5 pontos",
    label: "5 pontos",
    input: { ...baseline, anxiety: 3, controlWorry: 2 },
    expected: { score: 5, severityBand: "mild", suggestsFurtherEvaluation: false },
  },
  {
    id: "6 pontos",
    label: "6 pontos",
    input: { ...baseline, anxiety: 3, controlWorry: 3 },
    expected: { score: 6, severityBand: "mild", suggestsFurtherEvaluation: false },
  },
  {
    id: "9 pontos",
    label: "9 pontos",
    input: { ...baseline, anxiety: 3, controlWorry: 3, excessiveWorry: 3 },
    expected: { score: 9, severityBand: "mild", suggestsFurtherEvaluation: false },
  },
  {
    id: "10 pontos",
    label: "10 pontos",
    input: { ...baseline, anxiety: 3, controlWorry: 3, excessiveWorry: 3, relaxation: 1 },
    expected: { score: 10, severityBand: "moderate", suggestsFurtherEvaluation: true },
  },
  {
    id: "11 pontos",
    label: "11 pontos",
    input: { ...baseline, anxiety: 3, controlWorry: 3, excessiveWorry: 3, relaxation: 2 },
    expected: { score: 11, severityBand: "moderate", suggestsFurtherEvaluation: true },
  },
  {
    id: "14 pontos",
    label: "14 pontos",
    input: {
      ...baseline,
      anxiety: 3,
      controlWorry: 3,
      excessiveWorry: 3,
      relaxation: 3,
      restlessness: 2,
    },
    expected: { score: 14, severityBand: "moderate", suggestsFurtherEvaluation: true },
  },
  {
    id: "15 pontos",
    label: "15 pontos",
    input: {
      ...baseline,
      anxiety: 3,
      controlWorry: 3,
      excessiveWorry: 3,
      relaxation: 3,
      restlessness: 3,
    },
    expected: { score: 15, severityBand: "severe", suggestsFurtherEvaluation: true },
  },
  {
    id: "16 pontos",
    label: "16 pontos",
    input: {
      ...baseline,
      anxiety: 3,
      controlWorry: 3,
      excessiveWorry: 3,
      relaxation: 3,
      restlessness: 3,
      irritability: 1,
    },
    expected: { score: 16, severityBand: "severe", suggestsFurtherEvaluation: true },
  },
  {
    id: "21 pontos",
    label: "21 pontos",
    input: {
      ...baseline,
      anxiety: 3,
      controlWorry: 3,
      excessiveWorry: 3,
      relaxation: 3,
      restlessness: 3,
      irritability: 3,
      fear: 3,
    },
    expected: { score: 21, severityBand: "severe", suggestsFurtherEvaluation: true },
  },
] satisfies ClinicalFixture<Gad7Input, Expected>[];
