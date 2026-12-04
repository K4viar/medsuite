import { expect, test } from "bun:test";
import { pediatricCheck } from "../src";

const base = {
  ageMonths: 24,
  minimumAgeMonths: 24,
  weightKg: 12.5,
  indication: "Synthetic indication",
  sourceDocument: "Synthetic example v1",
  sourceLocation: "Section 8",
  sourceUrl: "https://pediatric.example.invalid/source",
} as const;
const medication = {
  ...base,
  kind: "medication",
  medicine: "Synthetic formulation",
  rule: "per_dose",
  mgKg: 8,
  administrationsPerDay: 2,
  maximumMgPerDose: 100,
  maximumMgPerDay: 200,
  strengthMg: 200,
  strengthMl: 5,
} as const;
const volume = { ...base, kind: "volume", mlKg: 10, maximumMl: 125 } as const;

test("matches the reviewed HTML arithmetic without trimming the dose to a maximum", () => {
  expect(pediatricCheck(medication)).toEqual({
    kind: "medication",
    mgPerDose: 100,
    mgPerDay: 200,
    mlPerDose: 2.5,
    concentrationMgMl: 40,
  });
  expect(pediatricCheck({ ...medication, rule: "per_day", dropsPerMl: 20 })).toEqual({
    kind: "medication",
    mgPerDose: 50,
    mgPerDay: 100,
    mlPerDose: 1.25,
    concentrationMgMl: 40,
    dropsPerDose: 25,
  });
  expect(pediatricCheck(volume)).toEqual({ kind: "volume", ml: 125 });
  expect(pediatricCheck({ ...volume, maximumMl: 125.01, ageMonths: 25 })).toEqual({
    kind: "volume",
    ml: 125,
  });
  for (const input of [
    { ...medication, ageMonths: 23.99 },
    { ...medication, maximumMgPerDose: 99.99 },
    { ...medication, maximumMgPerDay: 199.99 },
    { ...medication, administrationsPerDay: 1.5 },
    { ...medication, strengthMg: 0 },
    { ...medication, strengthMl: 0 },
    { ...medication, weightKg: Infinity },
    { ...medication, mgKg: 0.000001 },
    { ...medication, dropsPerMl: 0 },
    { ...medication, dropsPerMl: 0.000001 },
    { ...medication, sourceLocation: "" },
    { ...medication, sourceUrl: "http://pediatric.example.invalid" },
    { ...medication, medicine: " " },
    { ...volume, maximumMl: 124.99 },
    { ...volume, mlKg: 0.000001 },
    { ...volume, mlKg: 0 },
    { ...volume, ageMonths: -1 },
  ])
    expect(pediatricCheck(input)).toMatchObject({ kind: "blocked" });
});
