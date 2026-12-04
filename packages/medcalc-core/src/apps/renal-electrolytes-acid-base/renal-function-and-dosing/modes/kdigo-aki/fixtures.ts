import type { KdigoAkiInput } from "./schema";

const collectedAtUnixMinute = 29_000_000;

export const adultWithNormalUrine = {
  ageYears: 60,
  startedKrtForAki: false,
  urineWindows: [{ hours: 24, rateMlKgH: 0.8 }],
} satisfies KdigoAkiInput;

export function creatinine(
  baseline: number,
  current: number,
  intervalMinutes: number,
): KdigoAkiInput {
  return {
    baselineCreatinine: { mgDl: baseline, collectedAtUnixMinute },
    currentCreatinine: {
      mgDl: current,
      collectedAtUnixMinute: collectedAtUnixMinute + intervalMinutes,
    },
  };
}

// KDIGO 2012 recommendation 2.1.1 and Table 2. Samples are timed to isolate each criterion.
export const creatinineCases = [
  ["delta <0,3", 1, 1.29, 2880, 0],
  ["delta =0,3", 1, 1.3, 2880, 1],
  ["delta >0,3", 1, 1.31, 2880, 1],
  ["delta antes de 48 h", 1, 1.3, 2879, 1],
  ["delta depois de 48 h", 1, 1.3, 2881, null],
  ["razão <1,5", 1, 1.49, 10080, null],
  ["razão =1,5", 1, 1.5, 10080, 1],
  ["razão >1,5", 1, 1.51, 10080, 1],
  ["razão antes de sete dias", 1, 1.5, 10079, 1],
  ["razão após sete dias", 1, 1.5, 10081, null],
  ["razão <2", 1, 1.99, 10080, 1],
  ["razão =2", 1, 2.0, 10080, 2],
  ["razão >2", 1, 2.01, 10080, 2],
  ["razão <3", 1, 2.99, 10080, 2],
  ["razão =3", 1, 3.0, 10080, 3],
  ["razão >3", 1, 3.01, 10080, 3],
  ["creatinina <4 durante elevação aguda", 3.5, 3.99, 2880, 1],
  ["creatinina =4 durante elevação aguda", 3.5, 4.0, 2880, 3],
  ["creatinina >4 durante elevação aguda", 3.5, 4.01, 2880, 3],
  ["creatinina estável em 4", 4, 4, 2880, 0],
] satisfies [string, number, number, number, number | null][];

export const urineCases = [
  ["antes de 6h", 0.49, 5.99, null],
  ["em 6h", 0.49, 6, 1],
  ["acima de 6h", 0.49, 6.01, 1],
  ["taxa no limite de 0,5", 0.5, 6, 0],
  ["taxa acima de 0,5", 0.51, 6, 0],
  ["antes de 12h", 0.49, 11.99, 1],
  ["em 12h", 0.49, 12, 2],
  ["acima de 12h", 0.49, 12.01, 2],
  ["antes de 24h", 0.29, 23.99, 2],
  ["em 24h", 0.29, 24, 3],
  ["acima de 24h", 0.29, 24.01, 3],
  ["taxa no limite de 0,3", 0.3, 24, 2],
  ["taxa acima de 0,3", 0.31, 24, 2],
  ["anúria antes de 12h", 0, 11.99, 1],
  ["anúria em 12h", 0, 12, 3],
  ["anúria após 12h", 0, 12.01, 3],
  ["diurese acima de zero", 0.01, 12, 2],
] satisfies [string, number, number, number | null][];

export const pediatricCases = [
  [17, 34.9, 3],
  [17, 35, 0],
  [17, 35.1, 0],
  [18, 34.9, 0],
  [19, 34.9, 0],
] satisfies [number, number, number][];
