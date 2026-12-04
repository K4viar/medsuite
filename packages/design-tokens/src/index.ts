type HexColor = `#${string}`;

export const palette = {
  sage: {
    50: "#effaf7",
    100: "#d6f3eb",
    200: "#b4e7d8",
    300: "#83d5c1",
    400: "#51baa3",
    500: "#319d87",
    600: "#227e6e",
    700: "#196558",
    800: "#164f46",
    900: "#153f39",
    950: "#082723",
  },
  periwinkle: {
    50: "#f0f2ff",
    100: "#e1e6ff",
    200: "#cbd3ff",
    300: "#aab7fa",
    400: "#8897ee",
    500: "#6978df",
    600: "#515fca",
    700: "#414daf",
    800: "#373f8d",
    900: "#303774",
    950: "#20244d",
  },
} as const satisfies Record<string, Record<number, HexColor>>;

type ClinicalColor = "bg" | "surface" | "border" | "text" | "muted";
type SemanticColor = "accent" | "success" | "warning" | "danger" | "info";
type ThemeColor =
  | ClinicalColor
  | SemanticColor
  | `${SemanticColor}-surface`
  | "surface-subtle"
  | "surface-elevated"
  | "border-strong"
  | "primary"
  | "primary-hover"
  | "primary-foreground";
type Appearance = "light" | "dark";
type Theme = { colors: Record<ThemeColor, HexColor>; softShadow: string };

export const themes = {
  light: {
    colors: {
      bg: "#f6f7f9",
      surface: "#ffffff",
      "surface-subtle": "#f0f2f5",
      "surface-elevated": "#ffffff",
      border: "#dfe5ed",
      "border-strong": "#c8d2df",
      text: "#111827",
      muted: "#526073",
      primary: "#0f4c45",
      "primary-hover": "#0a3833",
      "primary-foreground": "#ffffff",
      accent: "#4f46e5",
      "accent-surface": "#eef2ff",
      success: "#059669",
      "success-surface": "#ecfdf5",
      warning: "#d97706",
      "warning-surface": "#fffbeb",
      danger: "#dc2626",
      "danger-surface": "#fef2f2",
      info: "#0284c7",
      "info-surface": "#f0f9ff",
    },
    softShadow: "0 1px 2px rgba(15, 23, 42, 0.04)",
  },
  dark: {
    colors: {
      bg: "#0b1120",
      surface: "#111827",
      "surface-subtle": "#172033",
      "surface-elevated": "#1b263b",
      border: "#233044",
      "border-strong": "#344560",
      text: "#f1f5f9",
      muted: "#94a3b8",
      primary: "#51baa3",
      "primary-hover": "#83d5c1",
      "primary-foreground": "#082723",
      accent: "#8897ee",
      "accent-surface": "#1e2245",
      success: "#34d399",
      "success-surface": "#062e24",
      warning: "#fbbf24",
      "warning-surface": "#2f2207",
      danger: "#f87171",
      "danger-surface": "#351218",
      info: "#38bdf8",
      "info-surface": "#0b2538",
    },
    softShadow: "0 1px 2px rgba(0, 0, 0, 0.24)",
  },
} as const satisfies Record<Appearance, Theme>;

export const printColors = {
  bg: themes.light.colors.surface,
  surface: themes.light.colors.surface,
  border: themes.light.colors.border,
  text: themes.light.colors.text,
  muted: themes.light.colors.muted,
} as const satisfies Record<ClinicalColor, HexColor>;

export const spacing = 4;
export const radius = {
  xs: 2,
  sm: 3,
  md: 4,
  lg: 5,
  xl: 6,
  "2xl": 8,
  "3xl": 10,
  "4xl": 12,
} as const;

export const typography = {
  sans: "Inter",
  webFallback: [
    "ui-sans-serif",
    "system-ui",
    "-apple-system",
    "BlinkMacSystemFont",
    '"Segoe UI"',
    "sans-serif",
  ],
} as const;

export const motion = {
  durationMs: 150,
  durationsMs: {
    fast: 120,
    normal: 180,
    slow: 240,
  },
  easing: "cubic-bezier(0.2, 0, 0, 1)",
  easings: {
    standard: "cubic-bezier(0.2, 0, 0, 1)",
    enter: "cubic-bezier(0.16, 1, 0.3, 1)",
    exit: "cubic-bezier(0.4, 0, 1, 1)",
    spring: "cubic-bezier(0.34, 1.25, 0.64, 1)",
  },
} as const;
