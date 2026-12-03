import type { GestCalcFormInput } from "./form";

export function getGestCalcReviewItems(form: GestCalcFormInput, errors: Record<string, string>) {
  const fields = [
    ...(form.mode === "DUM" || (form.mode === "USG" && form.dumDate)
      ? [{ key: "dumDate" as const, label: "Data da Última Menstruação" }]
      : []),
    ...(form.mode === "USG"
      ? [
          { key: "usgDate" as const, label: "Data do Exame" },
          { key: "usgWeeks" as const, label: "Semanas no ultrassom" },
          { key: "usgDays" as const, label: "Dias no ultrassom" },
        ]
      : []),
    ...(form.mode === "IG_MANUAL"
      ? [
          { key: "manualWeeks" as const, label: "Semanas atuais" },
          { key: "manualDays" as const, label: "Dias atuais" },
        ]
      : []),
  ];
  return fields.flatMap(
    ({ key, label }): { controlId: string; label: string; kind: "missing" | "invalid" }[] => {
      if (!form[key].trim()) return [{ controlId: `gest-calc-${key}`, label, kind: "missing" }];
      if (errors[key]) return [{ controlId: `gest-calc-${key}`, label, kind: "invalid" }];
      return [];
    },
  );
}
