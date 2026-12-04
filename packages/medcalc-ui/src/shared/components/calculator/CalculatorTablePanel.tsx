import type * as React from "react";

import { CalculatorPanel } from "./CalculatorPanel";
import { cx, type CalculatorTone } from "./styles";

interface CalculatorTablePanelProps extends Omit<
  React.HTMLAttributes<HTMLElement>,
  "children" | "title"
> {
  children?: React.ReactNode;
  title?: React.ReactNode;
  subtitle?: React.ReactNode;
  eyebrow?: React.ReactNode;
  tone?: CalculatorTone;
  tableClassName?: string;
}

export function CalculatorTablePanel({
  children,
  className,
  tableClassName,
  title,
  subtitle,
  eyebrow,
  tone = "neutral",
  ...props
}: CalculatorTablePanelProps) {
  return (
    <CalculatorPanel
      title={title}
      subtitle={subtitle}
      eyebrow={eyebrow}
      tone={tone}
      className={className}
      {...props}
    >
      <div className={cx("-mx-1 overflow-x-auto px-1", tableClassName)}>{children}</div>
    </CalculatorPanel>
  );
}
