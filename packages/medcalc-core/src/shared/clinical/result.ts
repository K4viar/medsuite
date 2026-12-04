export type ClinicalSeverity = "none" | "low" | "moderate" | "high" | "critical";

export type ClinicalRecommendationLevel =
  "none" | "consider" | "recommend" | "urgent" | "not-applicable";

export interface ClinicalWarning {
  level: "info" | "caution" | "danger";
  message: string;
}

export interface ClinicalInterpretation {
  severity: ClinicalSeverity;
  summary: string;
  recommendationLevel: ClinicalRecommendationLevel;
  recommendations: string[];
  warnings: ClinicalWarning[];
}
