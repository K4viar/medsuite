import type { UpperGiBleedFormInput } from "./form";

export function getUpperGiBleedReview(input: UpperGiBleedFormInput) {
  const checks = [
    ["melena", "Melena"],
    ["syncope", "Síncope"],
    ["hepaticDisease", "Doença hepática"],
    ["cardiacFailure", "Insuficiência cardíaca"],
  ] as const;
  return [
    { label: "Idade", value: input.ageYears, unit: "anos" },
    {
      label: input.bunUnit === "bun-mg-dl" ? "Nitrogênio ureico (BUN)" : "Ureia",
      value: input.bunValue,
      unit: input.bunUnit === "urea-mmol-l" ? "mmol/L" : "mg/dL",
    },
    { label: "Hemoglobina", value: input.hemoglobin, unit: "g/dL" },
    {
      label: "Sexo para limiar de hemoglobina",
      value: input.sex === "female" ? "Mulher" : input.sex === "male" ? "Homem" : "Não informado",
    },
    { label: "PAS", value: input.systolicBloodPressure, unit: "mmHg" },
    { label: "Pulso", value: input.pulse, unit: "bpm" },
    ...checks.map(([field, label]) => ({
      label,
      value: input[field] === true ? "Sim" : input[field] === false ? "Não" : "Não informado",
    })),
  ];
}
