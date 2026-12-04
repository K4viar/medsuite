import { ROCKALL_OPTIONS, type RockallFormInput } from "./form";

export function getRockallReview(form: RockallFormInput) {
  const items = [
    {
      label: "Etapa da avaliação",
      value: form.phase === "pre-endoscopy" ? "Antes da endoscopia" : "Após endoscopia",
    },
    {
      label: "Paciente com 18 anos ou mais?",
      value:
        form.adultStatus === "yes" ? "Sim" : form.adultStatus === "no" ? "Não" : "Não informado",
    },
  ];
  const fields = [
    ["age", "Idade"],
    ["shock", "Choque"],
    ["comorbidity", "Comorbidades"],
    ["diagnosis", "Diagnóstico endoscópico"],
    ["stigmata", "Estigmas de sangramento recente"],
  ] as const;
  for (const [field, label] of fields) {
    if (form.phase === "pre-endoscopy" && (field === "diagnosis" || field === "stigmata")) continue;
    const selected = ROCKALL_OPTIONS[field].find((option) => option.value === form[field]);
    items.push({ label, value: selected?.label ?? "Não informado" });
  }
  return items;
}
