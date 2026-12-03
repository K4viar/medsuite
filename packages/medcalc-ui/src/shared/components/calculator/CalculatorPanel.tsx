import type * as React from "react";

import { CalculatorBadge } from "./CalculatorBadge";
import {
  calculatorSurfaceClassName,
  calculatorToneStyles,
  cx,
  type CalculatorTone,
} from "./styles";

interface CalculatorPanelProps extends Omit<
  React.HTMLAttributes<HTMLElement>,
  "children" | "title"
> {
  children?: React.ReactNode;
  title?: React.ReactNode;
  subtitle?: React.ReactNode;
  eyebrow?: React.ReactNode;
  icon?: React.ReactNode;
  actions?: React.ReactNode;
  badge?: React.ReactNode;
  tone?: CalculatorTone;
  as?: "section" | "div" | "article";
  padding?: "compact" | "default" | "spacious";
  contentClassName?: string;
}

const paddingClassName = {
  compact: "p-3",
  default: "p-4",
  spacious: "p-5",
} as const;

export function CalculatorPanel({
  as,
  badge,
  children,
  className,
  contentClassName,
  eyebrow,
  icon,
  actions,
  subtitle,
  title,
  tone = "neutral",
  padding = "default",
  ...props
}: CalculatorPanelProps) {
  const Component = as ?? "section";
  const toneStyles = calculatorToneStyles[tone];
  const hasHeader = eyebrow || title || subtitle || icon || actions || badge;

  return (
    <Component
      className={cx(
        calculatorSurfaceClassName,
        toneStyles.panel,
        toneStyles.panelHover,
        paddingClassName[padding],
        className,
      )}
      {...props}
    >
      {hasHeader ? (
        <div className="mb-3 flex items-start justify-between gap-3">
          <div className="min-w-0 flex-1">
            {eyebrow ? (
              <p
                className={cx(
                  "mb-1 text-[10px] font-black uppercase tracking-[0.18em]",
                  toneStyles.eyebrow,
                )}
              >
                {eyebrow}
              </p>
            ) : null}
            <div className="flex items-start gap-2">
              {icon ? (
                <span
                  className={cx(
                    "mt-0.5 inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-xl border border-clinical-border bg-clinical-surface text-clinical-text",
                    toneStyles.panel,
                  )}
                >
                  {icon}
                </span>
              ) : null}
              <div className="min-w-0 flex-1">
                {title ? (
                  <h2 className={cx("text-sm font-black tracking-tight", toneStyles.title)}>
                    {title}
                  </h2>
                ) : null}
                {subtitle ? (
                  <p className="mt-1 text-sm leading-relaxed text-clinical-muted">{subtitle}</p>
                ) : null}
              </div>
            </div>
          </div>
          <div className="flex shrink-0 items-center gap-2">
            {typeof badge === "string" ? (
              <CalculatorBadge tone={tone}>{badge}</CalculatorBadge>
            ) : (
              badge
            )}
            {actions}
          </div>
        </div>
      ) : null}

      <div className={cx("min-w-0 [overflow-wrap:anywhere]", contentClassName)}>{children}</div>
    </Component>
  );
}
