export type CalculatorTone =
  "neutral" | "sage" | "periwinkle" | "rose" | "warning" | "danger" | "info" | "success";

export type CalculatorDensity = "compact" | "comfortable";

export function cx(...parts: (string | false | null | undefined)[]) {
  return parts.filter(Boolean).join(" ");
}

export const calculatorCanvasClassName =
  "text-clinical-text [--calculator-gap:0.25rem] [--calculator-stack-gap:0.25rem]";

export const calculatorInputClassName = cx(
  "min-h-11 w-full rounded-xl border border-slate-500 bg-clinical-bg px-3 py-2.5 text-sm font-semibold text-clinical-text transition-colors placeholder:text-clinical-muted focus:border-sage-700 focus:bg-white focus:ring-2 focus:ring-sage-700 dark:border-slate-500 dark:bg-slate-900/50 dark:focus:bg-slate-800 dark:focus:ring-sage-300 aria-invalid:border-rose-700 dark:aria-invalid:border-rose-300",
  "disabled:cursor-not-allowed disabled:opacity-60",
);

export const calculatorSelectClassName = cx(
  "min-h-11 w-full rounded-xl border border-slate-500 bg-clinical-bg px-3 py-2.5 text-sm font-semibold text-clinical-text transition-colors placeholder:text-clinical-muted focus:border-sage-700 focus:bg-white focus:ring-2 focus:ring-sage-700 dark:border-slate-500 dark:bg-slate-900/50 dark:focus:bg-slate-800 dark:focus:ring-sage-300 aria-invalid:border-rose-700 dark:aria-invalid:border-rose-300",
  "disabled:cursor-not-allowed disabled:opacity-60",
);

export const calculatorLabelClassName = "mb-1 block text-xs font-bold text-clinical-muted";

export const calculatorLegendClassName = "mb-1 block text-xs font-bold text-clinical-muted";

export const calculatorHelperClassName = "mt-1 text-xs leading-relaxed text-clinical-muted";

export const calculatorErrorClassName =
  "mt-1 text-xs font-semibold text-rose-700 dark:text-rose-300";

export const calculatorInsetClassName = cx(
  "rounded-xl border border-slate-100 bg-slate-50/80 px-3 py-2.5 dark:border-slate-700 dark:bg-slate-900/50",
);

export const calculatorInteractiveFocusClassName = cx(
  "focus-visible:ring-2 focus-visible:ring-sage-700 focus-visible:ring-offset-2 focus-visible:ring-offset-clinical-bg",
  "dark:focus-visible:ring-sage-300 dark:focus-visible:ring-offset-slate-950",
);

export const calculatorToneFocusClassName: Record<CalculatorTone, string> = {
  danger: "focus:border-rose-300 focus:ring-rose-200 dark:focus:ring-rose-900/40",
  info: "focus:border-cyan-300 focus:ring-cyan-200 dark:focus:ring-cyan-900/40",
  neutral: "focus:border-slate-300 focus:ring-slate-200 dark:focus:ring-slate-700",
  periwinkle:
    "focus:border-periwinkle-300 focus:ring-periwinkle-200 dark:focus:ring-periwinkle-900/40",
  rose: "focus:border-rose-300 focus:ring-rose-200 dark:focus:ring-rose-900/40",
  sage: "focus:border-sage-300 focus:ring-sage-200 dark:focus:ring-sage-900/40",
  success: "focus:border-emerald-300 focus:ring-emerald-200 dark:focus:ring-emerald-900/40",
  warning: "focus:border-amber-300 focus:ring-amber-200 dark:focus:ring-amber-900/40",
};

export const calculatorListClassName = "space-y-1.5 text-sm text-clinical-text";

export const calculatorSurfaceClassName = cx(
  "rounded-[1.5rem] border border-slate-50 bg-white text-clinical-text soft-shadow dark:border-slate-700 dark:bg-slate-800 dark:shadow-none",
);

export const calculatorToneStyles: Record<
  CalculatorTone,
  {
    panel: string;
    panelHover: string;
    accent: string;
    eyebrow: string;
    title: string;
    badge: string;
    note: string;
    metric: string;
    selected: string;
    option: string;
    result: string;
    resultValue: string;
  }
> = {
  neutral: {
    panel: "",
    panelHover: "hover:border-slate-200 dark:hover:border-slate-600",
    accent: "bg-slate-300 dark:bg-slate-500",
    eyebrow: "text-clinical-muted",
    title: "text-clinical-text",
    badge:
      "border border-slate-200 bg-slate-100 text-slate-700 dark:border-slate-600 dark:bg-slate-700 dark:text-slate-200",
    note: "border-slate-200 bg-slate-50/90 text-slate-700 dark:border-slate-700 dark:bg-slate-900/50 dark:text-slate-200",
    metric:
      "border-slate-100 bg-slate-50/80 text-clinical-text dark:border-slate-700 dark:bg-slate-900/50",
    selected:
      "border-slate-300 bg-slate-100 text-slate-900 shadow-sm dark:border-slate-500 dark:bg-slate-700 dark:text-slate-50",
    option:
      "border-slate-100 bg-slate-50/80 text-clinical-text hover:border-slate-200 hover:bg-slate-100 dark:border-slate-700 dark:bg-slate-900/50 dark:hover:border-slate-600 dark:hover:bg-slate-800",
    result:
      "border-slate-100 bg-gradient-to-br from-white to-slate-50 dark:border-slate-700 dark:from-slate-800 dark:to-slate-900",
    resultValue: "text-clinical-text",
  },
  sage: {
    panel: "border-sage-100 bg-sage-50/60 dark:border-sage-900/60 dark:bg-sage-950/20",
    panelHover: "hover:border-sage-200 dark:hover:border-sage-800",
    accent: "bg-sage-500",
    eyebrow: "text-sage-700 dark:text-sage-300",
    title: "text-sage-900 dark:text-sage-100",
    badge:
      "border border-sage-200 bg-white/80 text-sage-700 dark:border-sage-900/70 dark:bg-sage-950/50 dark:text-sage-300",
    note: "border-sage-200 bg-sage-50/90 text-sage-900 dark:border-sage-900/70 dark:bg-sage-950/30 dark:text-sage-100",
    metric:
      "border-sage-100 bg-white/80 text-sage-900 dark:border-sage-900/60 dark:bg-sage-950/30 dark:text-sage-100",
    selected:
      "border-sage-800 bg-sage-800 text-white shadow-sm dark:border-sage-300 dark:bg-sage-800 dark:text-white",
    option:
      "border-sage-100 bg-white/80 text-sage-950 hover:border-sage-200 hover:bg-sage-50 dark:border-sage-900/60 dark:bg-sage-950/20 dark:text-sage-100 dark:hover:border-sage-800 dark:hover:bg-sage-950/30",
    result:
      "border-sage-100 bg-gradient-to-br from-sage-50 to-white dark:border-sage-900/70 dark:from-sage-950/30 dark:to-slate-900",
    resultValue: "text-sage-900 dark:text-sage-100",
  },
  periwinkle: {
    panel:
      "border-periwinkle-100 bg-periwinkle-50/60 dark:border-periwinkle-900/60 dark:bg-periwinkle-950/20",
    panelHover: "hover:border-periwinkle-200 dark:hover:border-periwinkle-800",
    accent: "bg-periwinkle-500",
    eyebrow: "text-periwinkle-700 dark:text-periwinkle-300",
    title: "text-periwinkle-900 dark:text-periwinkle-100",
    badge:
      "border border-periwinkle-200 bg-white/80 text-periwinkle-700 dark:border-periwinkle-900/70 dark:bg-periwinkle-950/50 dark:text-periwinkle-300",
    note: "border-periwinkle-200 bg-periwinkle-50/90 text-periwinkle-900 dark:border-periwinkle-900/70 dark:bg-periwinkle-950/30 dark:text-periwinkle-100",
    metric:
      "border-periwinkle-100 bg-white/80 text-periwinkle-900 dark:border-periwinkle-900/60 dark:bg-periwinkle-950/30 dark:text-periwinkle-100",
    selected:
      "border-periwinkle-800 bg-periwinkle-800 text-white shadow-sm dark:border-periwinkle-300 dark:bg-periwinkle-800 dark:text-white",
    option:
      "border-periwinkle-100 bg-white/80 text-periwinkle-950 hover:border-periwinkle-200 hover:bg-periwinkle-50 dark:border-periwinkle-900/60 dark:bg-periwinkle-950/20 dark:text-periwinkle-100 dark:hover:border-periwinkle-800 dark:hover:bg-periwinkle-950/30",
    result:
      "border-periwinkle-100 bg-gradient-to-br from-periwinkle-50 to-white dark:border-periwinkle-900/70 dark:from-periwinkle-950/30 dark:to-slate-900",
    resultValue: "text-periwinkle-900 dark:text-periwinkle-100",
  },
  rose: {
    panel: "border-rose-100 bg-rose-50/60 dark:border-rose-900/60 dark:bg-rose-950/20",
    panelHover: "hover:border-rose-200 dark:hover:border-rose-800",
    accent: "bg-rose-500",
    eyebrow: "text-rose-700 dark:text-rose-300",
    title: "text-rose-900 dark:text-rose-100",
    badge:
      "border border-rose-200 bg-white/80 text-rose-700 dark:border-rose-900/70 dark:bg-rose-950/50 dark:text-rose-300",
    note: "border-rose-200 bg-rose-50/90 text-rose-900 dark:border-rose-900/70 dark:bg-rose-950/30 dark:text-rose-100",
    metric:
      "border-rose-100 bg-white/80 text-rose-900 dark:border-rose-900/60 dark:bg-rose-950/30 dark:text-rose-100",
    selected:
      "border-rose-800 bg-rose-800 text-white shadow-sm dark:border-rose-300 dark:bg-rose-800 dark:text-white",
    option:
      "border-rose-100 bg-white/80 text-rose-950 hover:border-rose-200 hover:bg-rose-50 dark:border-rose-900/60 dark:bg-rose-950/20 dark:text-rose-100 dark:hover:border-rose-800 dark:hover:bg-rose-950/30",
    result:
      "border-rose-100 bg-gradient-to-br from-rose-50 to-white dark:border-rose-900/70 dark:from-rose-950/30 dark:to-slate-900",
    resultValue: "text-rose-900 dark:text-rose-100",
  },
  warning: {
    panel: "border-amber-200 bg-amber-50/80 dark:border-amber-900/70 dark:bg-amber-950/20",
    panelHover: "hover:border-amber-300 dark:hover:border-amber-800",
    accent: "bg-amber-500",
    eyebrow: "text-amber-700 dark:text-amber-300",
    title: "text-amber-950 dark:text-amber-100",
    badge:
      "border border-amber-200 bg-white/80 text-amber-700 dark:border-amber-900/70 dark:bg-amber-950/50 dark:text-amber-300",
    note: "border-amber-200 bg-amber-50/90 text-amber-900 dark:border-amber-900/70 dark:bg-amber-950/30 dark:text-amber-100",
    metric:
      "border-amber-200 bg-white/80 text-amber-900 dark:border-amber-900/60 dark:bg-amber-950/30 dark:text-amber-100",
    selected:
      "border-amber-800 bg-amber-800 text-white shadow-sm dark:border-amber-300 dark:bg-amber-800 dark:text-white",
    option:
      "border-amber-200 bg-white/80 text-amber-950 hover:border-amber-300 hover:bg-amber-50 dark:border-amber-900/60 dark:bg-amber-950/20 dark:text-amber-100 dark:hover:border-amber-800 dark:hover:bg-amber-950/30",
    result:
      "border-amber-200 bg-gradient-to-br from-amber-50 to-white dark:border-amber-900/70 dark:from-amber-950/30 dark:to-slate-900",
    resultValue: "text-amber-950 dark:text-amber-100",
  },
  danger: {
    panel: "border-rose-200 bg-rose-50/80 dark:border-rose-900/70 dark:bg-rose-950/25",
    panelHover: "hover:border-rose-300 dark:hover:border-rose-800",
    accent: "bg-rose-600",
    eyebrow: "text-rose-700 dark:text-rose-300",
    title: "text-rose-950 dark:text-rose-100",
    badge:
      "border border-rose-200 bg-white/80 text-rose-700 dark:border-rose-900/70 dark:bg-rose-950/50 dark:text-rose-300",
    note: "border-rose-200 bg-rose-50/90 text-rose-900 dark:border-rose-900/70 dark:bg-rose-950/30 dark:text-rose-100",
    metric:
      "border-rose-200 bg-white/80 text-rose-900 dark:border-rose-900/60 dark:bg-rose-950/30 dark:text-rose-100",
    selected:
      "border-rose-800 bg-rose-800 text-white shadow-sm dark:border-rose-300 dark:bg-rose-800 dark:text-white",
    option:
      "border-rose-200 bg-white/80 text-rose-950 hover:border-rose-300 hover:bg-rose-50 dark:border-rose-900/60 dark:bg-rose-950/20 dark:text-rose-100 dark:hover:border-rose-800 dark:hover:bg-rose-950/30",
    result:
      "border-rose-200 bg-gradient-to-br from-rose-50 to-white dark:border-rose-900/70 dark:from-rose-950/30 dark:to-slate-900",
    resultValue: "text-rose-950 dark:text-rose-100",
  },
  info: {
    panel: "border-cyan-200 bg-cyan-50/80 dark:border-cyan-900/70 dark:bg-cyan-950/25",
    panelHover: "hover:border-cyan-300 dark:hover:border-cyan-800",
    accent: "bg-cyan-500",
    eyebrow: "text-cyan-700 dark:text-cyan-300",
    title: "text-cyan-950 dark:text-cyan-100",
    badge:
      "border border-cyan-200 bg-white/80 text-cyan-700 dark:border-cyan-900/70 dark:bg-cyan-950/50 dark:text-cyan-300",
    note: "border-cyan-200 bg-cyan-50/90 text-cyan-900 dark:border-cyan-900/70 dark:bg-cyan-950/30 dark:text-cyan-100",
    metric:
      "border-cyan-200 bg-white/80 text-cyan-900 dark:border-cyan-900/60 dark:bg-cyan-950/30 dark:text-cyan-100",
    selected:
      "border-cyan-800 bg-cyan-800 text-white shadow-sm dark:border-cyan-300 dark:bg-cyan-800 dark:text-white",
    option:
      "border-cyan-200 bg-white/80 text-cyan-950 hover:border-cyan-300 hover:bg-cyan-50 dark:border-cyan-900/60 dark:bg-cyan-950/20 dark:text-cyan-100 dark:hover:border-cyan-800 dark:hover:bg-cyan-950/30",
    result:
      "border-cyan-200 bg-gradient-to-br from-cyan-50 to-white dark:border-cyan-900/70 dark:from-cyan-950/30 dark:to-slate-900",
    resultValue: "text-cyan-950 dark:text-cyan-100",
  },
  success: {
    panel: "border-emerald-200 bg-emerald-50/80 dark:border-emerald-900/70 dark:bg-emerald-950/25",
    panelHover: "hover:border-emerald-300 dark:hover:border-emerald-800",
    accent: "bg-emerald-500",
    eyebrow: "text-emerald-700 dark:text-emerald-300",
    title: "text-emerald-950 dark:text-emerald-100",
    badge:
      "border border-emerald-200 bg-white/80 text-emerald-700 dark:border-emerald-900/70 dark:bg-emerald-950/50 dark:text-emerald-300",
    note: "border-emerald-200 bg-emerald-50/90 text-emerald-900 dark:border-emerald-900/70 dark:bg-emerald-950/30 dark:text-emerald-100",
    metric:
      "border-emerald-200 bg-white/80 text-emerald-900 dark:border-emerald-900/60 dark:bg-emerald-950/30 dark:text-emerald-100",
    selected:
      "border-emerald-800 bg-emerald-800 text-white shadow-sm dark:border-emerald-300 dark:bg-emerald-800 dark:text-white",
    option:
      "border-emerald-200 bg-white/80 text-emerald-950 hover:border-emerald-300 hover:bg-emerald-50 dark:border-emerald-900/60 dark:bg-emerald-950/20 dark:text-emerald-100 dark:hover:border-emerald-800 dark:hover:bg-emerald-950/30",
    result:
      "border-emerald-200 bg-gradient-to-br from-emerald-50 to-white dark:border-emerald-900/70 dark:from-emerald-950/30 dark:to-slate-900",
    resultValue: "text-emerald-950 dark:text-emerald-100",
  },
};
