import type * as React from "react";

import {
  buildScoreScaleGradient,
  getScoreScalePercent,
  resolveScoreScaleBand,
  type CalculatorScoreScaleBand,
} from "./CalculatorScoreScale.helpers";
import { calculatorToneStyles, cx } from "./styles";

interface CalculatorScoreScaleProps extends Omit<React.HTMLAttributes<HTMLDivElement>, "children"> {
  value: number | null | undefined;
  min: number;
  max: number;
  bands: readonly CalculatorScoreScaleBand[];
  ariaLabel: string;
  valueLabel?: React.ReactNode;
  emptyLabel?: React.ReactNode;
  unit?: React.ReactNode;
}

function getRangeLabel(band: CalculatorScoreScaleBand): string {
  if (band.max == null) return `${band.min}+`;
  if (band.min === band.max) return String(band.min);
  return `${band.min}-${band.max}`;
}

function formatValue(value: number, unit?: React.ReactNode): React.ReactNode {
  return unit ? (
    <>
      {value} {unit}
    </>
  ) : (
    value
  );
}

export function CalculatorScoreScale({
  ariaLabel,
  bands,
  className,
  emptyLabel = "Sem score",
  max,
  min,
  unit,
  value,
  valueLabel,
  ...props
}: CalculatorScoreScaleProps) {
  const percent = getScoreScalePercent(value, min, max);
  const numericValue = value != null && Number.isFinite(value) ? value : null;
  const activeBand = resolveScoreScaleBand(value, bands);
  const containerToneStyles = calculatorToneStyles[activeBand?.tone ?? "neutral"];
  const gradient = buildScoreScaleGradient(bands, min, max);
  const displayValue =
    numericValue !== null ? (valueLabel ?? formatValue(numericValue, unit)) : emptyLabel;
  const ariaProps =
    percent !== null && numericValue !== null
      ? {
          "aria-label": ariaLabel,
          "aria-valuemax": max,
          "aria-valuemin": min,
          "aria-valuenow": numericValue,
          "aria-valuetext": activeBand
            ? [
                numericValue,
                typeof unit === "string" ? unit : "",
                typeof activeBand.label === "string"
                  ? activeBand.label
                  : typeof activeBand.shortLabel === "string"
                    ? activeBand.shortLabel
                    : getRangeLabel(activeBand),
              ]
                .filter((part) => part !== "")
                .join(" · ")
            : undefined,
          role: "meter",
        }
      : { "aria-label": ariaLabel };

  return (
    <div
      className={cx("rounded-xl border p-3", containerToneStyles.metric, className)}
      {...ariaProps}
      {...props}
    >
      <div className="mb-2 flex items-center justify-between gap-3">
        <p className="min-w-0 wrap-anywhere text-[10px] font-black uppercase tracking-[0.18em] text-clinical-muted">
          {activeBand?.label ?? emptyLabel}
        </p>
        <p className="min-w-0 wrap-anywhere text-right text-xs font-black text-clinical-text">
          {displayValue}
        </p>
      </div>

      <div className="relative h-3 rounded-full" style={{ background: gradient }}>
        {percent !== null ? (
          <span
            className="absolute top-1/2 h-5 w-2 -translate-x-1/2 -translate-y-1/2 rounded-full border border-clinical-surface bg-clinical-text shadow-sm"
            style={{ left: `${percent}%` }}
            aria-hidden="true"
          />
        ) : null}
      </div>

      <div
        className="mt-2 grid gap-1"
        style={{ gridTemplateColumns: `repeat(${bands.length}, minmax(0, 1fr))` }}
      >
        {bands.map((band) => {
          const isActive = activeBand?.key === band.key;
          const toneStyles = calculatorToneStyles[band.tone];
          return (
            <div
              key={band.key}
              className={cx(
                "min-w-0 rounded-lg border px-1.5 py-1 text-center",
                isActive ? toneStyles.selected : toneStyles.metric,
              )}
            >
              <p className="wrap-anywhere text-[8px] font-black leading-tight">
                {getRangeLabel(band)}
              </p>
              <p
                className="wrap-anywhere text-[8px] font-bold leading-tight"
                title={typeof band.label === "string" ? band.label : undefined}
              >
                {band.shortLabel ?? band.label}
              </p>
            </div>
          );
        })}
      </div>
    </div>
  );
}
