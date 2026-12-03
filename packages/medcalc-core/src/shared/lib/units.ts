import { Brand } from "effect";

export type MgPerDl = number & Brand.Brand<"MgPerDl">;
export type AgeHours = number & Brand.Brand<"AgeHours">;

export const mgPerDl = Brand.make<MgPerDl>(
  (value) => (Number.isFinite(value) && value >= 0) || "Invalid bilirubin value in mg/dL",
);

export const ageHours = Brand.make<AgeHours>(
  (value) => (Number.isFinite(value) && value >= 0) || "Invalid age in hours",
);
