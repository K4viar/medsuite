import type * as React from "react";

import type { CalculatorTone } from "./styles";

export interface CalculatorScoreScaleBand {
  key: string;
  label: React.ReactNode;
  shortLabel?: React.ReactNode;
  min: number;
  max: number | null;
  tone: CalculatorTone;
}

const SCORE_SCALE_COLORS: Record<CalculatorTone, string> = {
  danger: "#e11d48",
  info: "#0284c7",
  neutral: "var(--clinical-muted)",
  periwinkle: "#6366f1",
  rose: "#e11d48",
  sage: "#10b981",
  success: "#10b981",
  warning: "#f59e0b",
};

export function getScoreScalePercent(
  value: number | null | undefined,
  min: number,
  max: number,
): number | null {
  if (
    value == null ||
    !Number.isFinite(value) ||
    !Number.isFinite(min) ||
    !Number.isFinite(max) ||
    min === max
  ) {
    return null;
  }

  const lower = Math.min(min, max);
  const upper = Math.max(min, max);
  const clamped = Math.min(Math.max(value, lower), upper);
  return ((clamped - lower) / (upper - lower)) * 100;
}

export function resolveScoreScaleBand(
  value: number | null | undefined,
  bands: readonly CalculatorScoreScaleBand[],
): CalculatorScoreScaleBand | null {
  if (value == null || !Number.isFinite(value)) return null;

  return (
    bands.find((band) => {
      const upper = band.max ?? Number.POSITIVE_INFINITY;
      return value >= band.min && value <= upper;
    }) ?? null
  );
}

export function buildScoreScaleGradient(
  bands: readonly CalculatorScoreScaleBand[],
  min: number,
  max: number,
): string {
  const neutral = SCORE_SCALE_COLORS.neutral;
  const sorted = bands.toSorted((a, b) => a.min - b.min);
  const stops: { color: string; start: number; end: number }[] = [];
  let covered = 0;

  for (const [index, band] of sorted.entries()) {
    const nextMin = sorted[index + 1]?.min;
    const end = band.max === null || nextMin === band.max + 1 ? (nextMin ?? max) : band.max;
    const startPercent = getScoreScalePercent(band.min, min, max);
    const endPercent = getScoreScalePercent(end, min, max);
    if (
      startPercent === null ||
      endPercent === null ||
      endPercent < startPercent ||
      endPercent < covered
    )
      continue;
    if (startPercent > covered) stops.push({ color: neutral, start: covered, end: startPercent });
    stops.push({
      color: SCORE_SCALE_COLORS[band.tone],
      start: Math.max(covered, startPercent),
      end: endPercent,
    });
    covered = endPercent;
  }

  if (covered < 100) stops.push({ color: neutral, start: covered, end: 100 });
  const first = stops[0];
  if (!first || stops.every(({ color }) => color === first.color)) return first?.color ?? neutral;
  return `linear-gradient(90deg, ${stops.map(({ color, start, end }) => `${color} ${start}% ${end}%`).join(", ")})`;
}
