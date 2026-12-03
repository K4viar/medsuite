import { useId, type ReactNode } from "react";

export type TabItem = { value: string; label: ReactNode; content: ReactNode };

export function Tabs({
  tabs,
  value,
  onChange,
  label,
  variant = "underline",
}: {
  tabs: readonly TabItem[];
  value: string;
  onChange: (value: string) => void;
  label: string;
  variant?: "underline" | "pill";
}) {
  const id = useId();
  return (
    <>
      <div
        role="tablist"
        tabIndex={-1}
        aria-label={label}
        className={`flex gap-1 overflow-x-auto p-1 ${variant === "pill" ? "rounded-lg bg-clinical-surface-subtle" : "border-b border-clinical-border"}`}
        onKeyDown={(event) => {
          const index = tabs.findIndex((tab) => tab.value === value);
          const next =
            event.key === "Home"
              ? 0
              : event.key === "End"
                ? tabs.length - 1
                : event.key === "ArrowLeft"
                  ? (index - 1 + tabs.length) % tabs.length
                  : event.key === "ArrowRight"
                    ? (index + 1) % tabs.length
                    : null;
          const tab = next === null ? undefined : tabs[next];
          if (!tab) return;
          event.preventDefault();
          onChange(tab.value);
          event.currentTarget.querySelectorAll("button")[next ?? 0]?.focus();
        }}
      >
        {tabs.map((tab, index) => {
          const selected = tab.value === value;
          return (
            <button
              key={tab.value}
              id={`${id}-tab-${index}`}
              type="button"
              role="tab"
              aria-controls={`${id}-panel-${index}`}
              aria-selected={selected}
              tabIndex={selected ? 0 : -1}
              onClick={() => onChange(tab.value)}
              className={`min-h-11 shrink-0 px-3 text-sm font-medium transition-[background-color,border-color,color,box-shadow] duration-[var(--motion-duration-fast)] focus-visible:outline-2 focus-visible:outline-clinical-primary md:min-h-9 ${variant === "pill" ? "rounded-md" : "border-b-2 border-transparent"} ${selected ? (variant === "pill" ? "bg-clinical-surface-elevated text-clinical-text soft-shadow" : "border-b-clinical-primary text-clinical-primary") : "text-clinical-muted hover:text-clinical-text"}`}
            >
              {tab.label}
            </button>
          );
        })}
      </div>
      {tabs.map((tab, index) => (
        <div
          key={tab.value}
          role="tabpanel"
          id={`${id}-panel-${index}`}
          aria-labelledby={`${id}-tab-${index}`}
          hidden={tab.value !== value}
          tabIndex={0}
          className="app-tab-panel focus-visible:outline-2 focus-visible:outline-clinical-primary"
        >
          {tab.content}
        </div>
      ))}
    </>
  );
}
