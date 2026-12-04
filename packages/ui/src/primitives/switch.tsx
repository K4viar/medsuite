export function Switch({
  checked,
  onChange,
  label,
  disabled = false,
}: {
  checked: boolean;
  onChange: (checked: boolean) => void;
  label: string;
  disabled?: boolean;
}) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={checked}
      disabled={disabled}
      onClick={() => onChange(!checked)}
      className="inline-flex min-h-11 items-center gap-3 rounded-md text-sm font-medium focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-clinical-primary disabled:opacity-50"
    >
      <span
        aria-hidden="true"
        className={`flex h-6 w-11 items-center rounded-full border px-0.5 transition-[background-color,border-color] duration-[var(--motion-duration-fast)] ${checked ? "border-clinical-primary bg-clinical-primary" : "border-clinical-muted bg-clinical-surface-subtle"}`}
      >
        <span
          className={`size-4 rounded-full transition-[transform,background-color] duration-[var(--motion-duration-normal)] ease-spring ${checked ? "translate-x-5.5 bg-clinical-primary-foreground" : "translate-x-0 bg-clinical-muted"}`}
        />
      </span>
      {label}
    </button>
  );
}
