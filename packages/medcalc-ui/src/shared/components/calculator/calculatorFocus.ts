import { useEffect, useRef } from "react";

import { useCalculatorCaseState } from "./patientTransferContext";

const calculatorControlSelector =
  'input:not([type="hidden"]):not(:disabled), select:not(:disabled), textarea:not(:disabled), button[aria-pressed]:not(:disabled), [role="radio"]:not(:disabled):not([aria-disabled="true"])';

function findCalculatorControl(root: HTMLElement, eligible: (control: HTMLElement) => boolean) {
  return [...root.querySelectorAll<HTMLElement>(calculatorControlSelector)].find(
    (control) =>
      !control.closest("[data-calculator-instrument], [inert]") &&
      !control.matches('[aria-disabled="true"]') &&
      control.getClientRects().length > 0 &&
      getComputedStyle(control).visibility === "visible" &&
      eligible(control),
  );
}

export function focusCalculatorInput(root: HTMLElement | null, fieldIds?: ReadonlySet<string>) {
  if (!root) return false;
  const first = findCalculatorControl(
    root,
    (control) =>
      !fieldIds || fieldIds.has(control.id) || fieldIds.has(control.closest("fieldset")?.id ?? ""),
  );
  first?.focus();
  return first !== undefined && root.ownerDocument.activeElement === first;
}

export function focusCalculatorValidation(root: HTMLElement | null) {
  if (!root) return;
  const control = findCalculatorControl(root, (element) =>
    Boolean(element.closest('[aria-invalid="true"]')),
  );
  const result = root.querySelector<HTMLElement>('[data-calculator-result="current"]');
  (control ?? result)?.focus();
}

export function focusConfirmedCalculatorResult(root: HTMLElement | null) {
  const result = root?.querySelector<HTMLElement>('[data-calculator-result="current"]');
  if (result) result.focus();
  else focusCalculatorInput(root);
}

export function useFocusAfterConfirmation<TInput>(input: TInput | null, hasEvaluation: boolean) {
  const caseState = useCalculatorCaseState();
  const pending = useRef<{ root: HTMLElement; input: TInput; originalFocus: Element | null }>(null);

  useEffect(() => {
    const confirmation = pending.current;
    if (!confirmation) return;
    if (!Object.is(confirmation.input, input) || !confirmation.root.isConnected) {
      pending.current = null;
      return;
    }
    if (!hasEvaluation) return;

    pending.current = null;
    const { root, originalFocus } = confirmation;
    const document = root.ownerDocument;
    if (document.activeElement === originalFocus || document.activeElement === document.body) {
      focusConfirmedCalculatorResult(root);
    }
  }, [input, hasEvaluation]);

  return (root: HTMLElement | null, confirmedInput: TInput) => {
    caseState?.markEdited();
    if (root)
      pending.current = {
        root,
        input: confirmedInput,
        originalFocus: root.ownerDocument.activeElement,
      };
  };
}
