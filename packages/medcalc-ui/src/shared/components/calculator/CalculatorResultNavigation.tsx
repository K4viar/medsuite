import type { CalculatorReviewState } from "./formStatus";
import { CalculatorActionButton } from "./CalculatorActionButton";

export function CalculatorResultNavigation({
  state,
  resultId,
  onReview,
}: {
  state: CalculatorReviewState;
  resultId: string;
  onReview?: () => void;
}) {
  if (state !== "current") return null;
  return (
    <nav aria-label="Navegação do resultado" className="flex flex-wrap gap-2 text-sm print:hidden">
      <CalculatorActionButton
        variant="ghost"
        className="min-h-11 underline"
        onClick={() => {
          const target = document.getElementById(resultId);
          const result =
            target?.querySelector<HTMLElement>('[data-calculator-result="current"]') ?? target;
          result?.focus();
        }}
      >
        Ver resultado
      </CalculatorActionButton>
      {onReview ? (
        <CalculatorActionButton variant="ghost" className="min-h-11 underline" onClick={onReview}>
          Revisar entradas
        </CalculatorActionButton>
      ) : null}
    </nav>
  );
}
