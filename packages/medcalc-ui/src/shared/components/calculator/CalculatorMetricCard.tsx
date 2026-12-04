import type * as React from "react";

import { calculatorToneStyles, cx, type CalculatorTone } from "./styles";

interface CalculatorMetricCardProps extends React.HTMLAttributes<HTMLDivElement> {
  label: React.ReactNode;
  value: React.ReactNode;
  helper?: React.ReactNode;
  tone?: CalculatorTone;
}

export function CalculatorMetricCard({
  className,
  helper,
  label,
  tone = "neutral",
  value,
  ...props
}: CalculatorMetricCardProps) {
  const toneStyles = calculatorToneStyles[tone];

  return (
    <div
      className={cx("rounded-xl border px-3 py-2.5 text-center", toneStyles.metric, className)}
      {...props}
    >
      <p className="text-[11px] font-bold uppercase tracking-[0.16em] text-clinical-muted">
        {label}
      </p>
      <p className="mt-1 text-2xl font-black tracking-tight text-clinical-text">{value}</p>
      {helper ? (
        <p className="mt-1 text-[11px] leading-relaxed text-clinical-muted">{helper}</p>
      ) : null}
    </div>
  );
}
