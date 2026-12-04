import { CalculatorActionButton } from "./CalculatorActionButton";

interface CalculatorClearSelectionButtonProps {
  label: string;
  onClear: () => void;
}

export function CalculatorClearSelectionButton({
  label,
  onClear,
}: CalculatorClearSelectionButtonProps) {
  return (
    <CalculatorActionButton
      size="sm"
      variant="ghost"
      aria-label={`Limpar ${label}`}
      data-calculator-clear-selection
      onClick={(event) => {
        const fieldset = event.currentTarget.closest("fieldset");
        onClear();
        fieldset?.querySelector<HTMLButtonElement>("button[aria-pressed]:not(:disabled)")?.focus();
      }}
    >
      Limpar
    </CalculatorActionButton>
  );
}
