import type * as React from "react";

import { calculatorToneStyles, cx, type CalculatorTone } from "./styles";

export interface CalculatorStatusScaleItem {
  key: string;
  label: React.ReactNode;
  shortLabel?: React.ReactNode;
  min?: number;
  max?: number | null;
  tone?: CalculatorTone;
}

interface CalculatorStatusScaleProps extends React.HTMLAttributes<HTMLDivElement> {
  items: readonly CalculatorStatusScaleItem[];
  activeKey?: string | null | undefined;
  size?: "sm" | "md";
  showRange?: boolean;
}

function formatRange(item: CalculatorStatusScaleItem): string | null {
  if (item.min == null) return null;
  if (item.max == null) return `${item.min}+`;
  return `${item.min}-${item.max}`;
}

export function CalculatorStatusScale({
  activeKey,
  className,
  items,
  showRange = true,
  size = "md",
  ...props
}: CalculatorStatusScaleProps) {
  return (
    <div
      className={cx(
        "grid overflow-hidden rounded-xl border border-clinical-border bg-clinical-surface",
        className,
      )}
      style={{ gridTemplateColumns: `repeat(${items.length}, minmax(0, 1fr))` }}
      {...props}
    >
      {items.map((item) => {
        const tone = item.tone ?? "neutral";
        const toneStyles = calculatorToneStyles[tone];
        const isActive = item.key === activeKey;
        const range = formatRange(item);

        return (
          <div
            key={item.key}
            className={cx(
              "min-w-0 border-r border-clinical-border text-center last:border-r-0",
              size === "sm" ? "px-1.5 py-1.5" : "px-2 py-2",
              isActive ? toneStyles.selected : toneStyles.metric,
            )}
          >
            {showRange && range ? (
              <p className={cx("font-black", size === "sm" ? "text-[8px]" : "text-[10px]")}>
                {range}
              </p>
            ) : null}
            <p
              className={cx(
                "wrap-anywhere font-bold leading-tight",
                size === "sm" ? "text-[8px]" : "text-[9px]",
              )}
              title={typeof item.label === "string" ? item.label : undefined}
            >
              {item.shortLabel ?? item.label}
            </p>
          </div>
        );
      })}
    </div>
  );
}
