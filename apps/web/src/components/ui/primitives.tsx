import { EmptyState as SharedEmptyState } from "@medsuite/ui";
import type {
  ButtonHTMLAttributes,
  InputHTMLAttributes,
  ReactNode,
  Ref,
  SelectHTMLAttributes,
  TextareaHTMLAttributes,
} from "react";
import { forwardRef } from "react";

const buttonBase =
  "inline-flex min-h-9 items-center justify-center gap-1.5 rounded-md text-[13px] font-medium transition-[background-color,border-color,color,box-shadow,transform] duration-[var(--motion-duration-fast)] active:scale-[0.98] disabled:active:scale-100 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-clinical-primary disabled:pointer-events-none disabled:opacity-50";

export function Button({
  variant = "primary",
  size = "md",
  className = "",
  ...props
}: ButtonHTMLAttributes<HTMLButtonElement> & {
  variant?: "primary" | "secondary" | "ghost" | "danger";
  size?: "sm" | "md" | "icon";
  ref?: Ref<HTMLButtonElement>;
}) {
  const variantClass = {
    primary: "btn-primary",
    secondary:
      "border border-clinical-border-strong bg-clinical-surface text-clinical-text hover:bg-clinical-surface-subtle",
    ghost: "text-clinical-text hover:bg-clinical-surface-subtle",
    danger:
      "border border-clinical-danger/40 bg-clinical-danger-surface text-clinical-danger-ink hover:border-clinical-danger",
  }[variant];
  const sizeClass = {
    sm: "min-h-8 px-2 text-xs md:min-h-7",
    md: "px-2.5 md:min-h-8",
    icon: "size-9 shrink-0 md:size-8 md:min-h-8",
  }[size];

  return (
    <button className={`${buttonBase} ${variantClass} ${sizeClass} ${className}`} {...props} />
  );
}

const controlBase =
  "rounded-md border border-clinical-border-strong bg-clinical-surface px-2.5 text-sm text-clinical-text outline-none transition-[border-color,box-shadow] placeholder:text-clinical-muted focus:border-clinical-primary focus:ring-2 focus:ring-clinical-primary disabled:opacity-60";

function controlWidth(className: string, fullWidth = true) {
  if (/(?:^|\s)w-\S+/u.test(className)) return "";
  return fullWidth ? "w-full" : "w-fit";
}

export const Input = forwardRef<HTMLInputElement, InputHTMLAttributes<HTMLInputElement>>(
  function InputLocal({ className = "", ...props }, ref) {
    return (
      <input
        ref={ref}
        className={`min-h-9 md:min-h-8 ${controlBase} ${controlWidth(className)} ${className}`}
        {...props}
      />
    );
  },
);

export function Textarea({
  className = "",
  ...props
}: TextareaHTMLAttributes<HTMLTextAreaElement> & { ref?: Ref<HTMLTextAreaElement> }) {
  return (
    <textarea
      className={`min-h-20 py-1.5 ${controlBase} ${controlWidth(className)} ${className}`}
      {...props}
    />
  );
}

export function Select({
  className = "",
  fullWidth = true,
  ...props
}: SelectHTMLAttributes<HTMLSelectElement> & {
  fullWidth?: boolean;
  ref?: Ref<HTMLSelectElement>;
}) {
  return (
    <select
      className={`min-h-9 md:min-h-8 ${controlBase} ${controlWidth(className, fullWidth)} ${className}`}
      {...props}
    />
  );
}

export function Field({ label, children }: { label: string; children: ReactNode }) {
  return (
    <label className="grid gap-1 text-xs font-medium text-clinical-text">
      <span>{label}</span>
      {children}
    </label>
  );
}

export function Panel({ children, className = "" }: { children: ReactNode; className?: string }) {
  return (
    <section
      className={`soft-shadow min-w-0 rounded-lg border border-clinical-border bg-clinical-surface p-3 md:p-3.5 ${className}`}
    >
      {children}
    </section>
  );
}

export function SectionHeader({
  title,
  description,
  action,
}: {
  title: string;
  description?: string;
  action?: ReactNode;
}) {
  return (
    <div className="mb-2.5 flex flex-wrap items-center justify-between gap-2">
      <div className="min-w-0">
        <h2 className="text-sm font-semibold tracking-tight text-clinical-text">{title}</h2>
        {description ? <p className="mt-0.5 text-xs text-clinical-muted">{description}</p> : null}
      </div>
      {action}
    </div>
  );
}

export function EmptyState({ children }: { children: ReactNode }) {
  return <SharedEmptyState>{children}</SharedEmptyState>;
}

export function Badge({
  children,
  tone = "slate",
}: {
  children: ReactNode;
  tone?: "slate" | "green" | "amber" | "red" | "blue";
}) {
  const toneClass = {
    slate: "border-clinical-border bg-clinical-surface-subtle text-clinical-muted",
    green: "border-clinical-success/25 bg-clinical-success-surface text-clinical-success-ink",
    amber: "border-clinical-warning/30 bg-clinical-warning-surface text-clinical-warning-ink",
    red: "border-clinical-danger/30 bg-clinical-danger-surface text-clinical-danger-ink",
    blue: "border-clinical-info/25 bg-clinical-info-surface text-clinical-info-ink",
  }[tone];

  return (
    <span
      className={`inline-flex items-center rounded-md border px-1.5 py-0.5 text-[11px] leading-tight font-medium tabular-nums transition-colors duration-[var(--motion-duration-fast)] ${toneClass}`}
    >
      {children}
    </span>
  );
}
