import type { PneumoniaDispositionFormInput } from "./form";

export function getPneumoniaDispositionReview(input: PneumoniaDispositionFormInput) {
  const numeric = [
    ["respiratoryRate", "FR", "irpm"],
    ["systolicBloodPressure", "PAS", "mmHg"],
    ["temperatureC", "Temperatura", "°C"],
    ["pulse", "Pulso", "bpm"],
    ["arterialPh", "pH arterial", ""],
    ["sodium", "Sódio", "mEq/L"],
    ["glucose", "Glicose", "mg/dL"],
    ["hematocrit", "Hematócrito", "%"],
  ] as const;
  const checks = [
    ["nursingHomeResident", "Residente de instituição"],
    ["neoplasticDisease", "Doença neoplásica"],
    ["liverDisease", "Doença hepática"],
    ["congestiveHeartFailure", "Insuficiência cardíaca"],
    ["cerebrovascularDisease", "Doença cerebrovascular"],
    ["renalDisease", "Doença renal"],
    ["alteredMentalStatus", "Estado mental alterado"],
    ["pleuralEffusion", "Derrame pleural"],
  ] as const;
  const bunLabels = {
    "bun-mg-dl": "BUN mg/dL",
    "urea-mg-dl": "Ureia mg/dL",
    "urea-mmol-l": "Ureia mmol/L",
  } as const;
  return [
    { label: "Idade", value: input.ageYears, unit: "anos" },
    {
      label: "Sexo",
      value: input.sex === "male" ? "Homem" : input.sex === "female" ? "Mulher" : "Não informado",
    },
    ...numeric.map(([field, label, unit]) => ({ label, value: input[field], unit })),
    { label: bunLabels[input.bunUnit], value: input.bunValue },
    {
      label: input.oxygenationUnit === "spo2-percent" ? "SpO₂" : "PaO₂",
      value: input.oxygenationValue,
      unit: input.oxygenationUnit === "spo2-percent" ? "%" : "mmHg",
    },
    ...checks.map(([field, label]) => ({
      label,
      value: input[field] === true ? "Sim" : input[field] === false ? "Não" : "Não informado",
    })),
  ];
}
