import type { CalculatorReviewItem, CalculatorReviewState } from "./formStatus";

export function CalculatorFormStatus({
  state,
  items,
  message,
}: {
  state: CalculatorReviewState;
  items: readonly CalculatorReviewItem[];
  message?: string | undefined;
}) {
  if (state === "calculating" || (state === "current" && !message)) return null;
  const uniqueItems = [...new Map(items.map((item) => [item.controlId, item])).values()];
  const missing = uniqueItems.filter((item) => item.kind === "missing").length;
  const invalid = uniqueItems.filter((item) => item.kind === "invalid").length;
  return (
    <div className="text-sm text-clinical-muted">
      <p>
        {message ??
          (state === "awaiting-confirmation"
            ? "Revise e confirme as respostas para ver o resultado."
            : state === "invalid"
              ? "Revise as entradas indicadas."
              : "Preencha as entradas necessárias.")}
      </p>
      {missing || invalid ? (
        <p>
          {[
            missing ? `${missing} ${missing === 1 ? "pendente" : "pendentes"}` : "",
            invalid ? `${invalid} para revisar` : "",
          ]
            .filter(Boolean)
            .join(" · ")}
        </p>
      ) : null}
      {uniqueItems.length ? (
        <ul className="mt-1 flex flex-wrap gap-x-3 gap-y-1">
          {uniqueItems.map((item) => (
            <li key={item.controlId}>
              <button
                type="button"
                className="underline focus-visible:outline focus-visible:outline-2"
                onClick={() => {
                  if (item.onReview) {
                    item.onReview();
                    return;
                  }
                  const target = document.getElementById(item.controlId);
                  if (target?.matches("input, select, textarea, button")) target.focus();
                  else
                    target
                      ?.querySelector<HTMLElement>(
                        "input:not(:disabled), select:not(:disabled), textarea:not(:disabled), button:not(:disabled)",
                      )
                      ?.focus();
                }}
              >
                {item.kind === "missing" ? "Pendente" : "Revisar"}: {item.label}
              </button>
            </li>
          ))}
        </ul>
      ) : null}
    </div>
  );
}
