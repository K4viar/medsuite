import type { Curb65FormInput } from "./form";

export function getCurb65Review(input: Curb65FormInput) {
  return [
    { label: "Idade", value: input.ageYears, unit: "anos" },
    {
      label: "Confusão",
      value: input.confusion === "yes" ? "Sim" : input.confusion === "no" ? "Não" : "Não informado",
    },
    { label: "Frequência respiratória", value: input.respiratoryRate, unit: "irpm" },
    { label: "PAS", value: input.systolicBloodPressure, unit: "mmHg" },
    { label: "PAD", value: input.diastolicBloodPressure, unit: "mmHg" },
    ...(input.mode === "curb-65"
      ? [
          {
            label: "Ureia ou BUN",
            value: input.ureaValue,
            unit:
              input.ureaUnit === "mmol-l"
                ? "mmol/L"
                : input.ureaUnit === "mg-dl"
                  ? "mg/dL"
                  : "BUN mg/dL",
          },
        ]
      : []),
  ];
}
