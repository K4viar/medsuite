import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { Phq9Input, phq9ResultSchema } from "./schema";

type Result = typeof phq9ResultSchema.Type;
type Interpretation = Result["interpretation"];
type Expected = Pick<Result, "score"> &
  Partial<
    Pick<
      Result,
      "brazilianScreenPositive" | "itemNineStatus" | "originalScreenPositive" | "severityBand"
    >
  > & {
    interpretation?: Pick<Interpretation, "recommendationLevel"> & {
      warnings: Pick<Interpretation["warnings"][number], "level">[];
    };
  };

const baseline = {
  interest: 0,
  mood: 0,
  sleep: 0,
  energy: 0,
  appetite: 0,
  selfWorth: 0,
  concentration: 0,
  psychomotor: 0,
  selfHarm: 0,
} satisfies Phq9Input;

// Kroenke 2001, Tabelas 1–3. Santos 2013, Tabela 2. Linha de Cuidado do MS e DHA-AI 6025.04, Figura 1.
export const fixtures = [
  {
    id: "0, mínima",
    label: "0, mínima",
    input: baseline,
    expected: {
      score: 0,
      severityBand: "minimal",
      brazilianScreenPositive: false,
      originalScreenPositive: false,
    },
  },
  {
    id: "4, mínima",
    label: "4, mínima",
    input: { ...baseline, interest: 3, mood: 1 },
    expected: {
      score: 4,
      severityBand: "minimal",
      brazilianScreenPositive: false,
      originalScreenPositive: false,
    },
  },
  {
    id: "5, leve",
    label: "5, leve",
    input: { ...baseline, interest: 3, mood: 2 },
    expected: {
      score: 5,
      severityBand: "mild",
      brazilianScreenPositive: false,
      originalScreenPositive: false,
    },
  },
  {
    id: "6, leve",
    label: "6, leve",
    input: { ...baseline, interest: 3, mood: 3 },
    expected: {
      score: 6,
      severityBand: "mild",
      brazilianScreenPositive: false,
      originalScreenPositive: false,
    },
  },
  {
    id: "8, leve e abaixo do corte do MS",
    label: "8, leve e abaixo do corte do MS",
    input: { ...baseline, interest: 3, mood: 3, sleep: 2 },
    expected: {
      score: 8,
      severityBand: "mild",
      brazilianScreenPositive: false,
      originalScreenPositive: false,
    },
  },
  {
    id: "9, leve e positivo pelo MS",
    label: "9, leve e positivo pelo MS",
    input: { ...baseline, interest: 3, mood: 3, sleep: 3 },
    expected: {
      score: 9,
      severityBand: "mild",
      brazilianScreenPositive: true,
      originalScreenPositive: false,
    },
  },
  {
    id: "10, moderada e positivo nas duas referências",
    label: "10, moderada e positivo nas duas referências",
    input: { ...baseline, interest: 3, mood: 3, sleep: 3, energy: 1 },
    expected: {
      score: 10,
      severityBand: "moderate",
      brazilianScreenPositive: true,
      originalScreenPositive: true,
    },
  },
  {
    id: "11, moderada",
    label: "11, moderada",
    input: { ...baseline, interest: 3, mood: 3, sleep: 3, energy: 2 },
    expected: {
      score: 11,
      severityBand: "moderate",
      brazilianScreenPositive: true,
      originalScreenPositive: true,
    },
  },
  {
    id: "14, moderada",
    label: "14, moderada",
    input: { ...baseline, interest: 3, mood: 3, sleep: 3, energy: 3, appetite: 2 },
    expected: {
      score: 14,
      severityBand: "moderate",
      brazilianScreenPositive: true,
      originalScreenPositive: true,
    },
  },
  {
    id: "15, moderadamente grave",
    label: "15, moderadamente grave",
    input: { ...baseline, interest: 3, mood: 3, sleep: 3, energy: 3, appetite: 3 },
    expected: {
      score: 15,
      severityBand: "moderately-severe",
      brazilianScreenPositive: true,
      originalScreenPositive: true,
    },
  },
  {
    id: "16, moderadamente grave",
    label: "16, moderadamente grave",
    input: { ...baseline, interest: 3, mood: 3, sleep: 3, energy: 3, appetite: 3, selfWorth: 1 },
    expected: {
      score: 16,
      severityBand: "moderately-severe",
      brazilianScreenPositive: true,
      originalScreenPositive: true,
    },
  },
  {
    id: "19, moderadamente grave",
    label: "19, moderadamente grave",
    input: {
      ...baseline,
      interest: 3,
      mood: 3,
      sleep: 3,
      energy: 3,
      appetite: 3,
      selfWorth: 3,
      concentration: 1,
    },
    expected: {
      score: 19,
      severityBand: "moderately-severe",
      brazilianScreenPositive: true,
      originalScreenPositive: true,
    },
  },
  {
    id: "20, grave",
    label: "20, grave",
    input: {
      ...baseline,
      interest: 3,
      mood: 3,
      sleep: 3,
      energy: 3,
      appetite: 3,
      selfWorth: 3,
      concentration: 2,
    },
    expected: {
      score: 20,
      severityBand: "severe",
      brazilianScreenPositive: true,
      originalScreenPositive: true,
    },
  },
  {
    id: "21, grave",
    label: "21, grave",
    input: {
      ...baseline,
      interest: 3,
      mood: 3,
      sleep: 3,
      energy: 3,
      appetite: 3,
      selfWorth: 3,
      concentration: 3,
    },
    expected: {
      score: 21,
      severityBand: "severe",
      brazilianScreenPositive: true,
      originalScreenPositive: true,
    },
  },
  {
    id: "27, grave",
    label: "27, grave",
    input: {
      ...baseline,
      interest: 3,
      mood: 3,
      sleep: 3,
      energy: 3,
      appetite: 3,
      selfWorth: 3,
      concentration: 3,
      psychomotor: 3,
      selfHarm: 3,
    },
    expected: {
      score: 27,
      severityBand: "severe",
      brazilianScreenPositive: true,
      originalScreenPositive: true,
    },
  },
  {
    id: "Item 9 positivo com total 1",
    label: "Item 9 positivo com total 1",
    input: { ...baseline, selfHarm: 1 },
    expected: {
      score: 1,
      severityBand: "minimal",
      brazilianScreenPositive: false,
      originalScreenPositive: false,
      itemNineStatus: "positive",
      interpretation: { recommendationLevel: "urgent", warnings: [{ level: "danger" }] },
    },
  },
  {
    id: "Item 9 positivo com total 2",
    label: "Item 9 positivo com total 2",
    input: { ...baseline, selfHarm: 2 },
    expected: {
      score: 2,
      severityBand: "minimal",
      itemNineStatus: "positive",
      interpretation: { recommendationLevel: "urgent", warnings: [{ level: "danger" }] },
    },
  },
  {
    id: "Item 9 positivo com total incompleto",
    label: "Item 9 positivo com total incompleto",
    input: { selfHarm: 1 },
    expected: {
      score: null,
      severityBand: null,
      itemNineStatus: "positive",
      interpretation: { recommendationLevel: "urgent", warnings: [{ level: "danger" }] },
    },
  },
  {
    id: "Item 9 sem resposta",
    label: "Item 9 sem resposta",
    input: { interest: 3 },
    expected: {
      score: null,
      itemNineStatus: "unanswered",
      interpretation: { recommendationLevel: "none", warnings: [{ level: "caution" }] },
    },
  },
] satisfies ClinicalFixture<Phq9Input, Expected>[];
