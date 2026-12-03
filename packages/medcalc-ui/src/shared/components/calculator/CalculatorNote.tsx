import type * as React from "react";

import { calculatorToneStyles, cx, type CalculatorTone } from "./styles";

interface CalculatorNoteProps extends Omit<
  React.HTMLAttributes<HTMLDivElement>,
  "children" | "title"
> {
  children?: React.ReactNode;
  title?: React.ReactNode;
  showSeverity?: boolean;
  tone?: CalculatorTone;
}

export function CalculatorNote({
  children,
  className,
  title,
  showSeverity,
  tone = "warning",
  ...props
}: CalculatorNoteProps) {
  const severity =
    tone === "danger" ? "Alerta crítico" : tone === "warning" ? "Atenção" : "Informação";
  const toneStyles = calculatorToneStyles[tone];

  return (
    <div className={cx("rounded-2xl border px-4 py-3", toneStyles.note, className)} {...props}>
      {showSeverity ? <p className="mb-1 text-xs font-bold">{severity}</p> : null}
      {title ? <h3 className="text-sm font-black tracking-tight">{title}</h3> : null}
      <div className={cx(title ? "mt-2" : "", "text-sm leading-relaxed")}>{children}</div>
    </div>
  );
}
