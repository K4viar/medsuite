import type { ReactNode } from "react";

export function EmptyState({
  title,
  icon,
  children,
  action,
}: {
  title?: string;
  icon?: ReactNode;
  children?: ReactNode;
  action?: ReactNode;
}) {
  return (
    <div className="grid justify-items-center gap-2 rounded-xl border border-dashed border-clinical-border-strong bg-clinical-surface-subtle/50 px-4 py-7 text-center text-sm text-clinical-muted">
      {icon ? (
        <div
          aria-hidden="true"
          className="grid size-10 place-items-center rounded-xl bg-clinical-surface text-clinical-primary"
        >
          {icon}
        </div>
      ) : null}
      {title ? <p className="font-semibold text-clinical-text">{title}</p> : null}
      {children}
      {action ? <div className="mt-1">{action}</div> : null}
    </div>
  );
}
