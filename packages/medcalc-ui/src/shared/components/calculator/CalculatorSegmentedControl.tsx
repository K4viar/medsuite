import { useId, type ReactNode } from "react";
import type * as React from "react";

import {
  calculatorErrorClassName,
  calculatorInteractiveFocusClassName,
  calculatorToneStyles,
  cx,
  type CalculatorTone,
} from "./styles";

export interface CalculatorSegmentedItem<TValue extends string> {
  value: TValue;
  label: React.ReactNode;
  description?: React.ReactNode;
  disabled?: boolean;
}

type CalculatorSegmentedControlProps<TValue extends string> = Omit<
  React.HTMLAttributes<HTMLElement>,
  "onChange"
> & {
  as?: "fieldset" | "div";
  items: readonly CalculatorSegmentedItem<TValue>[];
  value: TValue | null;
  tone?: CalculatorTone;
  error?: ReactNode;
  optionAlignment?: "start" | "center";
} & (
    | { allowDeselect: true; onChange: (value: TValue | null) => void }
    | { allowDeselect?: false; onChange: (value: TValue) => void }
  );

export function CalculatorSegmentedControl<TValue extends string>({
  allowDeselect,
  as,
  optionAlignment = "start",
  className,
  error,
  items,
  onChange,
  tone = "neutral",
  value,
  ...props
}: CalculatorSegmentedControlProps<TValue>) {
  const Component = as ?? "fieldset";
  const toneStyles = calculatorToneStyles[tone];
  const errorId = useId();

  return (
    <Component
      className={cx(
        "grid gap-2 rounded-2xl border border-clinical-border bg-clinical-bg p-2",
        items.length === 2
          ? "grid-cols-2"
          : items.length === 3
            ? "grid-cols-3"
            : "grid-cols-1 sm:grid-cols-2",
        className,
      )}
      {...props}
      aria-describedby={
        [props["aria-describedby"], error ? errorId : undefined].filter(Boolean).join(" ") ||
        undefined
      }
      aria-invalid={error ? true : props["aria-invalid"]}
    >
      {items.map((item) => {
        const isSelected = item.value === value;

        return (
          <button
            key={item.value}
            type="button"
            disabled={item.disabled}
            aria-pressed={isSelected}
            data-deselectable={allowDeselect ? "true" : undefined}
            onClick={() => {
              if (allowDeselect && isSelected) onChange(null);
              else onChange(item.value);
            }}
            className={cx(
              "min-h-11 rounded-xl border px-3 py-2 transition-[background-color,border-color,color,box-shadow,transform] duration-[var(--motion-duration-fast)] active:scale-[0.985] disabled:active:scale-100",
              optionAlignment === "center" ? "text-center" : "text-left",
              calculatorInteractiveFocusClassName,
              isSelected ? toneStyles.selected : toneStyles.option,
              item.disabled ? "cursor-not-allowed opacity-50" : "",
            )}
          >
            <div className="text-sm font-bold leading-snug">{item.label}</div>
            {item.description ? (
              <div className="mt-1 text-[11px] leading-relaxed opacity-80">{item.description}</div>
            ) : null}
          </button>
        );
      })}
      {error ? (
        <p
          id={errorId}
          role="alert"
          aria-atomic="true"
          className={cx("col-span-full", calculatorErrorClassName)}
        >
          {error}
        </p>
      ) : null}
    </Component>
  );
}
