import type * as React from "react";

import { calculatorToneStyles, cx, type CalculatorTone } from "./styles";

interface CalculatorEmptyStateProps {
  icon?: React.ReactNode;
  title: React.ReactNode;
  description?: React.ReactNode;
  tone?: CalculatorTone;
  density?: "compact" | "default";
  action?: React.ReactNode;
  className?: string;
}

export function CalculatorEmptyState({
  action,
  className,
  density = "default",
  description,
  icon,
  title,
  tone = "neutral",
}: CalculatorEmptyStateProps) {
  const toneStyles = calculatorToneStyles[tone];

  return (
    <div
      className={cx(
        "rounded-2xl border border-dashed text-center",
        toneStyles.metric,
        density === "compact" ? "px-4 py-5" : "px-5 py-6",
        className,
      )}
    >
      {icon ? (
        <div className="mx-auto mb-3 flex h-12 w-12 items-center justify-center rounded-2xl bg-clinical-surface text-clinical-muted">
          {icon}
        </div>
      ) : null}
      <p className="text-sm font-bold text-clinical-text">{title}</p>
      {description ? (
        <p className="mt-1 text-xs leading-relaxed text-clinical-muted">{description}</p>
      ) : null}
      {action ? <div className="mt-4">{action}</div> : null}
    </div>
  );
}
