import { VTE_CHECK_FIELDS, type VteDiagnosticFormInput } from "./form";

export function buildVteReview(input: VteDiagnosticFormInput, name: string) {
  return [
    { label: "Instrumento em uso", value: name },
    ...(input.ageYears !== "" ? [{ label: "Idade", value: input.ageYears, unit: "anos" }] : []),
    ...(input.mode === "age-adjusted-d-dimer" || input.mode === "years"
      ? [
          {
            label: "Probabilidade pré-teste",
            value:
              input.pretestProbability === "low"
                ? "Baixa"
                : input.pretestProbability === "intermediate"
                  ? "Intermediária"
                  : input.pretestProbability === "high"
                    ? "Alta"
                    : "Não informada",
          },
        ]
      : []),
    ...VTE_CHECK_FIELDS[input.mode].map(([field, label]) => ({
      label,
      value: input[field] === true ? "Sim" : input[field] === false ? "Não" : "Não informado",
    })),
    ...((input.mode === "age-adjusted-d-dimer" || input.mode === "years") && input.dDimer !== ""
      ? [
          {
            label: "D-dímero",
            value: input.dDimer,
            unit: input.dDimerUnit === "feu-ng-ml" ? "ng/mL FEU" : "ng/mL DDU",
          },
        ]
      : []),
  ];
}
