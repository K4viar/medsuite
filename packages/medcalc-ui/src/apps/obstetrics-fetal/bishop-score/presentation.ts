import type { BishopScoreFormInput } from "./form";

const fields = [
  { key: "dilationCm", controlId: "bishop-dilation", label: "Dilatação" },
  { key: "effacementPercent", controlId: "bishop-effacement", label: "Apagamento" },
  { key: "station", controlId: "bishop-station", label: "Estação" },
  { key: "consistency", controlId: "bishop-consistency", label: "Consistência" },
  { key: "position", controlId: "bishop-position", label: "Posição" },
] as const;

export function getBishopReviewItems(input: BishopScoreFormInput, errors: Record<string, string>) {
  return fields.flatMap(
    ({
      key,
      controlId,
      label,
    }): { controlId: string; label: string; kind: "missing" | "invalid" }[] => {
      const value = input[key];
      const missing = value === null || (typeof value === "string" && value.trim() === "");
      if (missing) return [{ controlId, label, kind: "missing" as const }];
      if (errors[key]) return [{ controlId, label, kind: "invalid" as const }];
      return [];
    },
  );
}
