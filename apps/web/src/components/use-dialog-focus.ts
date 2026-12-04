import type { RefObject } from "react";
import { useLayoutEffect, useEffectEvent } from "react";

const focusableSelector = [
  "button:not([disabled])",
  "a[href]",
  "input:not([disabled])",
  "select:not([disabled])",
  "textarea:not([disabled])",
  '[tabindex]:not([tabindex="-1"])',
].join(",");

export function useDialogFocus(
  dialogRef: RefObject<HTMLElement | null>,
  onClose: () => void,
  canClose = true,
  closeOnBackdrop = false,
): void {
  const closeOnEscape = useEffectEvent((event: KeyboardEvent) => {
    if (canClose) {
      event.preventDefault();
      onClose();
    }
  });

  const closeOnCancel = useEffectEvent((event: Event) => {
    event.preventDefault();
    if (canClose) onClose();
  });

  const dismissBackdrop = useEffectEvent((event: MouseEvent) => {
    const dialog = dialogRef.current;
    if (!canClose || !dialog || event.target !== dialog) return;
    const bounds = dialog.getBoundingClientRect();
    if (
      event.clientX < bounds.left ||
      event.clientX > bounds.right ||
      event.clientY < bounds.top ||
      event.clientY > bounds.bottom
    )
      onClose();
  });

  useLayoutEffect(() => {
    const previousFocus =
      document.activeElement instanceof HTMLElement ? document.activeElement : null;
    const dialog = dialogRef.current;
    if (dialog instanceof HTMLDialogElement) {
      dialog.showModal();
      dialog.addEventListener("cancel", closeOnCancel);
      if (closeOnBackdrop) dialog.addEventListener("click", dismissBackdrop);
    }
    const initial =
      dialog?.querySelector<HTMLElement>("[data-dialog-initial-focus]") ??
      dialog?.querySelector<HTMLElement>(focusableSelector) ??
      dialog;
    initial?.focus();

    const handleKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        if (!(dialog instanceof HTMLDialogElement)) closeOnEscape(event);
        return;
      }
      if (event.key !== "Tab" || !dialog) {
        return;
      }
      const focusable = [...dialog.querySelectorAll<HTMLElement>(focusableSelector)].filter(
        (element) =>
          !element.closest("[inert], [hidden], [aria-hidden='true']") &&
          element.getClientRects().length > 0 &&
          getComputedStyle(element).visibility !== "hidden",
      );
      if (focusable.length === 0) {
        event.preventDefault();
        dialog.focus();
        return;
      }
      const first = focusable[0];
      const last = focusable.at(-1);
      if (
        !(document.activeElement instanceof HTMLElement) ||
        !focusable.includes(document.activeElement)
      ) {
        event.preventDefault();
        (event.shiftKey ? last : first)?.focus();
        return;
      }
      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last?.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first?.focus();
      }
    };

    document.addEventListener("keydown", handleKeyDown);
    return () => {
      document.removeEventListener("keydown", handleKeyDown);
      if (dialog instanceof HTMLDialogElement) {
        dialog.removeEventListener("cancel", closeOnCancel);
        dialog.removeEventListener("click", dismissBackdrop);
        dialog.close();
      }
      if (previousFocus?.isConnected) previousFocus.focus();
    };
  }, [dialogRef, closeOnBackdrop]);
}
