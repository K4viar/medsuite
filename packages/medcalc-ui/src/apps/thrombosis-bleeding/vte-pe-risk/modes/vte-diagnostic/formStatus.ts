import { parseVteDiagnosticForm, VTE_CHECK_FIELDS, type VteDiagnosticFormInput } from "./form";

export function vteReviewItems(input: VteDiagnosticFormInput) {
  const errors = parseVteDiagnosticForm(input).fieldErrors;
  const fields: { name: keyof VteDiagnosticFormInput; controlId: string; label: string }[] = [
    { name: "ageYears", controlId: "vte-age", label: "Idade" },
    ...(input.mode === "years" || input.mode === "age-adjusted-d-dimer"
      ? [{ name: "dDimer" as const, controlId: "vte-ddimer", label: "D-dímero" }]
      : []),
    ...(input.mode === "age-adjusted-d-dimer"
      ? [
          {
            name: "pretestProbability" as const,
            controlId: "vte-pretest",
            label: "Probabilidade pré-teste",
          },
        ]
      : []),
    ...VTE_CHECK_FIELDS[input.mode].map(([name, label]) => ({
      name,
      controlId: `vte-${name}`,
      label,
    })),
  ];
  return fields
    .filter((field) => errors[field.name])
    .map((field) => ({
      controlId: field.controlId,
      label: field.label,
      kind:
        input[field.name] === undefined || input[field.name] === ""
          ? ("missing" as const)
          : ("invalid" as const),
    }));
}
