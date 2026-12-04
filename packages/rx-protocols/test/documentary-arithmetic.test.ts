import { expect, test } from "bun:test";

type Fraction = readonly [numerator: bigint, denominator: bigint];

function decimal(text: string): Fraction {
  const [integer = "", fraction = ""] = text.split(".");
  return [BigInt(integer + fraction), 10n ** BigInt(fraction.length)];
}

function add([a, b]: Fraction, [c, d]: Fraction): Fraction {
  return [a * d + c * b, b * d];
}

function multiply([a, b]: Fraction, [c, d]: Fraction): Fraction {
  return [a * c, b * d];
}

function divide([a, b]: Fraction, [c, d]: Fraction): Fraction {
  return [a * d, b * c];
}

function concentration(mass: string, medicineMl: string, diluentMl: string): Fraction {
  const m = decimal(mass);
  const v = decimal(medicineMl);
  const d = decimal(diluentMl);
  const finalVolume = add(v, d);
  if (m[0] <= 0n || v[0] < 0n || d[0] < 0n || finalVolume[0] <= 0n)
    throw new RangeError("Invalid mass or final volume");
  return divide(m, finalVolume);
}

function hourlyRate(perMinute: string): Fraction {
  const rate = decimal(perMinute);
  if (rate[0] < 0n) throw new RangeError("Negative rate");
  return multiply(rate, [60n, 1n]);
}

const additiveEpinephrine = () => concentration("1000", "1", "500");
const salineMass = add(
  multiply(decimal("890"), decimal(".009")),
  multiply(decimal("110"), decimal(".2")),
);
const dose70Kg = (dosePerKg: string) => multiply(decimal(dosePerKg), [70n, 1n]);
const cases = [
  [
    "C01",
    "165",
    "mcg/mL",
    "10 mg × 1000 mcg/mg ÷ (10+90) mL",
    [concentration("10000", "10", "90")],
    ["100"],
  ],
  [
    "C02",
    "166",
    "mcg/mL",
    "1000 mcg ÷ (1+500) mL",
    [additiveEpinephrine()],
    ["1.996007984031936127744510978"],
  ],
  [
    "C03",
    "166",
    "mL/h",
    "[0.5, 2] mL/min × 60 min/h",
    [hourlyRate(".5"), hourlyRate("2")],
    ["30.0", "120"],
  ],
  [
    "C04",
    "165–166",
    "ratio",
    "100 mcg/mL ÷ (1000/501 mcg/mL)",
    [divide([100n, 1n], additiveEpinephrine())],
    ["50.10000000000000000000000000"],
  ],
  [
    "C05",
    "166",
    "mcg/min",
    "4 mL/h × 100 mcg/mL ÷ 60 min/h",
    [divide(multiply(decimal("4"), decimal("100")), decimal("60"))],
    ["6.666666666666666666666666667"],
  ],
  [
    "C06",
    "166",
    "mcg/min",
    "4 mL/h × (1000/501) mcg/mL ÷ 60 min/h",
    [divide(multiply(decimal("4"), additiveEpinephrine()), decimal("60"))],
    ["0.1330671989354624085163007319"],
  ],
  [
    "C07",
    "95",
    "UI/mL",
    "100 UI ÷ (1+100) mL",
    [concentration("100", "1", "100")],
    ["0.9900990099009900990099009901"],
  ],
  ["C08", "95", "UI/h", "0.1 UI/kg/h × 70 kg", [dose70Kg(".1")], ["7.0"]],
  [
    "C09",
    "134",
    "% m/v",
    "(890 mL × 0.009 g/mL + 110 mL × 0.2 g/mL) ÷ 1000 mL × 100",
    [multiply(divide(salineMass, decimal("1000")), decimal("100"))],
    ["3.00100"],
  ],
  ["C10", "155", "UI/mL", "60 UI ÷ (3+57) mL", [concentration("60", "3", "57")], ["1"]],
  ["C11", "155", "UI/mL", "20 UI ÷ (1+99) mL", [concentration("20", "1", "99")], ["0.2"]],
  [
    "C12",
    "196–198",
    "mL at 50 mg/mL",
    "1.5 mg/kg × 70 kg ÷ 50 mg/mL",
    [divide(dose70Kg("1.5"), decimal("50"))],
    ["2.1"],
  ],
  ["C13", "196–197", "mg", "0.3 mg/kg × 70 kg", [dose70Kg(".3")], ["21.0"]],
  [
    "C14",
    "97",
    "mEq/L",
    "132 + 1.6 × ((300−100)/100)",
    [add(decimal("132"), multiply(decimal("1.6"), divide([300n - 100n, 1n], decimal("100"))))],
    ["135.2"],
  ],
] as const;

function expectEqual([a, b]: Fraction, [c, d]: Fraction) {
  expect(a * d).toBe(c * b);
}

test("documentary arithmetic C01–C14 agrees with the original Decimal outputs within 1e-24", () => {
  for (const [id, , , , results, sourceResults] of cases) {
    expect(results).toHaveLength(sourceResults.length);
    for (const [index, [a, b]] of results.entries()) {
      const [c, d] = decimal(sourceResults[index]!);
      const delta = a * d - c * b;
      expect((delta < 0n ? -delta : delta) * 10n ** 24n < b * d, id).toBe(true);
    }
  }
});

test("concentration cases equal the five independently specified source fractions", () => {
  for (const [mass, medication, diluent, fraction] of [
    ["10000", "10", "90", [100n, 1n]],
    ["1000", "1", "500", [1000n, 501n]],
    ["100", "1", "100", [100n, 101n]],
    ["60", "3", "57", [1n, 1n]],
    ["20", "1", "99", [1n, 5n]],
  ] as const)
    expectEqual(concentration(mass, medication, diluent), fraction);
});

test("documentary input boundaries, independent sodium and 70 kg dose checks, and source identifiers", () => {
  for (const [mass, medication, diluent] of [
    ["0", "1", "100"],
    ["1", "0", "0"],
    ["1", "-1", "100"],
    ["1", "1", "-100"],
  ] as const)
    expect(() => concentration(mass, medication, diluent)).toThrow(RangeError);
  expect(() => hourlyRate("-1")).toThrow(RangeError);
  expectEqual(hourlyRate(".5"), [30n, 1n]);
  expectEqual(hourlyRate("2"), [120n, 1n]);
  expectEqual(salineMass, [3001n, 100n]);
  expectEqual(cases[8][4][0], decimal("3.001"));
  expectEqual(dose70Kg("1.5"), [105n, 1n]);
  expectEqual(dose70Kg(".3"), [21n, 1n]);
  expectEqual(divide(dose70Kg("1.5"), decimal("50")), decimal("2.1"));
  expectEqual(cases[13][4][0], decimal("135.2"));
  expect(new Set(cases.map(([id]) => id)).size).toBe(cases.length);
  expect(cases.every(([, pages, unit, formula]) => pages && formula && unit)).toBe(true);
});
