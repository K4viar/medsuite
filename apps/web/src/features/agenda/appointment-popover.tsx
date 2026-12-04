import { X } from "lucide-react";
import { useEffect, useRef, type ReactNode } from "react";
import { Button } from "../../components/ui/primitives";

export function AppointmentPopover({
  title,
  anchor,
  onClose,
  children,
}: {
  title: string;
  anchor: HTMLElement;
  onClose: () => void;
  children: ReactNode;
}) {
  const popover = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const element = popover.current;
    if (!element) return undefined;
    element.showPopover({ source: anchor });
    const bounds = anchor.getBoundingClientRect();
    const left = Math.max(8, Math.min(bounds.left, window.innerWidth - element.offsetWidth - 8));
    const top = Math.max(
      8,
      Math.min(bounds.bottom + 4, window.innerHeight - element.offsetHeight - 8),
    );
    element.style.left = `${left}px`;
    element.style.top = `${top}px`;
    element.style.maxHeight = `${window.innerHeight - top - 8}px`;
    element.querySelector("button")?.focus();
    return () => {
      if (element.matches(":popover-open")) element.hidePopover();
    };
  }, [anchor]);
  return (
    <dialog
      ref={popover}
      popover="auto"
      aria-label={title}
      onToggle={(event) => {
        if (event.newState === "closed") onClose();
      }}
      className="fixed inset-auto m-0 max-h-[calc(100dvh-1rem)] w-[min(34rem,calc(100vw-1rem))] overflow-auto rounded-xl border border-clinical-border bg-clinical-surface p-4 text-clinical-text shadow-xl"
    >
      <div className="mb-2 flex items-center justify-between gap-3">
        <h2 className="font-semibold">{title}</h2>
        <Button
          type="button"
          variant="ghost"
          aria-label="Fechar"
          onClick={() => popover.current?.hidePopover()}
        >
          <X size={18} aria-hidden="true" />
        </Button>
      </div>
      <div className="grid gap-3">{children}</div>
    </dialog>
  );
}
