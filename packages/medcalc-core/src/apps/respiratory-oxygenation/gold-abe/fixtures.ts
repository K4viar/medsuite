import type { GoldAbeInput } from "./schema";

// GOLD 2026 Figure 2.13 and PCDT 2025 Quadro 3.
export const baseline: GoldAbeInput = {
  fev1FvcRatio: 0.65,
  moderateExacerbations: 0,
  severeExacerbations: 0,
  cat: 9,
};

export const abeCases = [
  [{ fev1FvcRatio: 0.699 }, "A"],
  [{ fev1FvcRatio: 0.7 }, null],
  [{ fev1FvcRatio: 0.701 }, null],
  [{ cat: 9 }, "A"],
  [{ cat: 10 }, "B"],
  [{ cat: 11 }, "B"],
  [{ mmrc: 1, symptomScale: "mmrc" }, "A"],
  [{ mmrc: 2, symptomScale: "mmrc" }, "B"],
  [{ mmrc: 3, symptomScale: "mmrc" }, "B"],
  [{ moderateExacerbations: 1 }, "E"],
  [{ moderateExacerbations: 2 }, "E"],
  [{ severeExacerbations: 1 }, "E"],
  [{ severeExacerbations: 2 }, "E"],
  [{ edition: "pcdt-2025", moderateExacerbations: 1, cat: 10 }, "B"],
  [{ edition: "pcdt-2025", moderateExacerbations: 2 }, "E"],
  [{ edition: "pcdt-2025", moderateExacerbations: 3 }, "E"],
  [{ edition: "pcdt-2025", severeExacerbations: 1 }, "E"],
  [{ moderateExacerbations: 1, cat: undefined }, "E"],
  [{ cat: undefined }, null],
  [{ mmrc: 2 }, null],
] satisfies [Partial<GoldAbeInput>, "A" | "B" | "E" | null][];

// GOLD 2026 Figure 2.10, post-bronchodilator percent predicted.
export const gradeCases = [
  [29.9, 4],
  [30, 3],
  [30.1, 3],
  [49.9, 3],
  [50, 2],
  [50.1, 2],
  [79.9, 2],
  [80, 1],
  [80.1, 1],
] satisfies [number, 1 | 2 | 3 | 4][];
