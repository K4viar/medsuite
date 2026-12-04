import { QSOFA_FIELDS } from "./content";
import type { FieldErrors, RawQSofaFormState, RawSofaFormState } from "./formState";

export function getQSofaInputReview(form: RawQSofaFormState) {
  return QSOFA_FIELDS.map((field) => ({
    label: field.resultLabel,
    value: form[field.key] === null ? "Não informado" : form[field.key] ? "Sim" : "Não",
  }));
}

export function getClassicInputReview(form: RawSofaFormState, errors: FieldErrors) {
  const cardiovascular = form.cardiovascular;
  const rows = [
    { path: "respiratory.pao2", label: "PaO₂", value: form.respiratory.pao2, unit: "mmHg" },
    {
      path: "respiratory.fio2",
      label: "FiO₂ (fração ou %)",
      value: form.respiratory.fio2,
      unit: "",
    },
    {
      path: "respiratory.respiratorySupport",
      label: "Suporte respiratório",
      value:
        form.respiratory.respiratorySupport === "yes"
          ? "Sim"
          : form.respiratory.respiratorySupport === "no"
            ? "Não"
            : "",
      unit: "",
    },
    {
      path: "coagulation.platelets",
      label: "Plaquetas",
      value: form.coagulation.platelets,
      unit: "x10³/µL",
    },
    {
      path: "hepatic.bilirubin",
      label: "Bilirrubina",
      value: form.hepatic.bilirubin,
      unit: "mg/dL",
    },
    { path: "cardiovascular.map", label: "PAM", value: cardiovascular.map, unit: "mmHg" },
    {
      path: "cardiovascular.vasoactiveStatus",
      label: "Agentes vasoativos",
      value:
        cardiovascular.vasoactiveStatus === "none"
          ? "Nenhum"
          : cardiovascular.vasoactiveStatus === "present"
            ? "Em uso"
            : "",
      unit: "",
    },
    ...(cardiovascular.vasoactiveStatus === "present" && cardiovascular.dopamineInUse
      ? [
          {
            path: "cardiovascular.dopamineDose",
            label: "Dopamina",
            value: cardiovascular.dopamineDose,
            unit: "mcg/kg/min",
          },
        ]
      : []),
    ...(cardiovascular.vasoactiveStatus === "present" && cardiovascular.dobutamineInUse
      ? [{ path: "cardiovascular.dobutamineInUse", label: "Dobutamina", value: "Em uso", unit: "" }]
      : []),
    ...(cardiovascular.vasoactiveStatus === "present" && cardiovascular.epinephrineInUse
      ? [
          {
            path: "cardiovascular.epinephrineDose",
            label: "Adrenalina",
            value: cardiovascular.epinephrineDose,
            unit: "mcg/kg/min",
          },
        ]
      : []),
    ...(cardiovascular.vasoactiveStatus === "present" && cardiovascular.norepinephrineInUse
      ? [
          {
            path: "cardiovascular.norepinephrineDose",
            label: "Noradrenalina",
            value: cardiovascular.norepinephrineDose,
            unit: "mcg/kg/min",
          },
        ]
      : []),
    { path: "neurologic.glasgow", label: "Glasgow", value: form.neurologic.glasgow, unit: "" },
    { path: "renal.creatinine", label: "Creatinina", value: form.renal.creatinine, unit: "mg/dL" },
    {
      path: "renal.urineOutput",
      label: "Diurese em 24 h",
      value: form.renal.urineOutput,
      unit: "mL/dia",
    },
  ];
  return rows
    .filter((row) => row.value !== "" && !errors[row.path])
    .map(({ label, value, unit }) => ({ label, value, unit }));
}
