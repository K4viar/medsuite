import type * as React from "react";

import { CalculatorPanel } from "./CalculatorPanel";
import { cx, type CalculatorTone } from "./styles";

interface CalculatorChartPanelProps extends Omit<
  React.HTMLAttributes<HTMLElement>,
  "children" | "title"
> {
  children?: React.ReactNode;
  title?: React.ReactNode;
  subtitle?: React.ReactNode;
  eyebrow?: React.ReactNode;
  tone?: CalculatorTone;
  chartClassName?: string;
}

export function CalculatorChartPanel({
  children,
  chartClassName,
  className,
  title,
  subtitle,
  eyebrow,
  tone = "neutral",
  ...props
}: CalculatorChartPanelProps) {
  return (
    <CalculatorPanel
      title={title}
      subtitle={subtitle}
      eyebrow={eyebrow}
      tone={tone}
      className={className}
      {...props}
    >
      <div className={cx("overflow-hidden rounded-[1.25rem]", chartClassName)}>{children}</div>
    </CalculatorPanel>
  );
}
