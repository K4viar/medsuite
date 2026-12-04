import { useId, type ReactNode, type FocusEventHandler } from "react";
import { CalculatorField } from "./CalculatorField";
import { CalculatorSegmentedControl } from "./CalculatorSegmentedControl";
import type { CalculatorTone } from "./styles";

export interface CalculatorBooleanChoiceProps {
  id?: string;
  name?: string;
  value: boolean | null | undefined;
  onChange: (value: boolean | null) => void;
  label: ReactNode;
  description?: ReactNode;
  error?: ReactNode;
  badge?: ReactNode;
  onBlur?: FocusEventHandler<HTMLElement>;
  tone?: CalculatorTone;
}

export function CalculatorBooleanChoice({
  id,
  name,
  value,
  onChange,
  onBlur,
  label,
  description,
  error,
  badge,
  tone = "sage",
}: CalculatorBooleanChoiceProps) {
  const generatedId = useId();
  const controlId = id ?? generatedId;
  return (
    <CalculatorField
      as="fieldset"
      inputId={controlId}
      legend={label}
      helper={description}
      error={error}
      action={badge}
      onBlur={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget)) onBlur?.(event);
      }}
    >
      <CalculatorSegmentedControl
        as="div"
        data-form-choice={name}
        allowDeselect
        optionAlignment="center"
        tone={tone}
        items={calculatorSegmentedControlItems}
        value={value === true ? "yes" : value === false ? "no" : null}
        onChange={(next) => onChange(next === null ? null : next === "yes")}
      />
      {value == null ? <p className="mt-1 text-xs text-clinical-muted">Sem resposta</p> : null}
    </CalculatorField>
  );
}

const calculatorSegmentedControlItems = [
  { value: "yes", label: "Sim" },
  { value: "no", label: "Não" },
] as const;
