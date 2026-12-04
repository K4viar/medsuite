import type { PatientSafetyEntry } from "@medsuite/contracts/patient-safety";
import type { PatientLongitudinalContext } from "@medsuite/contracts/realtime/encounter-api";
import type { RevisionEntityType } from "@medsuite/contracts/revision";
import type {
  listCertificates,
  listConsultations,
  listExamRequests,
  listPrescriptions,
} from "../../lib/api";
import { useState } from "react";
import { Field, Panel, Select, SectionHeader } from "../../components/ui/primitives";
import { certificateLabel, safetyCategoryLabel } from "./helpers";
import { labAnalyteLabel, labValueLabel } from "@medsuite/client-runtime/lab-review";
import { RevisionHistory } from "./revision-history";

const noLabs: PatientLongitudinalContext["labs"] = [];

export function PatientRevisionPanel({
  patientId,
  consultations,
  prescriptions,
  examRequests,
  certificates,
  safetyEntries,
  labs = noLabs,
}: {
  patientId: string;
  consultations: Awaited<ReturnType<typeof listConsultations>>["consultations"];
  prescriptions: Awaited<ReturnType<typeof listPrescriptions>>["prescriptions"];
  examRequests: Awaited<ReturnType<typeof listExamRequests>>["examRequests"];
  certificates: Awaited<ReturnType<typeof listCertificates>>["medicalCertificates"];
  safetyEntries: PatientSafetyEntry[];
  labs?: PatientLongitudinalContext["labs"];
}) {
  const summaryOption = {
    entityType: "clinicalSummary" as const,
    entityId: patientId,
    label: "Resumo clínico",
  };
  const patientOption = {
    entityType: "patient" as const,
    entityId: patientId,
    label: "Cadastro e identidade",
  };
  const options: Array<{ entityType: RevisionEntityType; entityId: string; label: string }> = [
    patientOption,
    summaryOption,
    ...consultations.map((item) => ({
      entityType: "consultation" as const,
      entityId: item.id,
      label: `Consulta: ${item.title}`,
    })),
    ...prescriptions.map((item) => ({
      entityType: "prescription" as const,
      entityId: item.id,
      label: `Receita: ${item.medications.map((med) => med.medicationName).join(", ")}`,
    })),
    ...examRequests.map((item) => ({
      entityType: "examRequest" as const,
      entityId: item.id,
      label: `Exames: ${item.requestedExams.join(", ")}`,
    })),
    ...certificates.map((item) => ({
      entityType: "medicalCertificate" as const,
      entityId: item.id,
      label: `Atestado: ${certificateLabel(item.certificateType)}`,
    })),
    ...safetyEntries.map((item) => ({
      entityType: "patientSafetyEntry" as const,
      entityId: item.id,
      label: `${safetyCategoryLabel(item.category)}: ${item.label}`,
    })),
    ...labs.map((item) => ({
      entityType: "labResult" as const,
      entityId: item.id,
      label: `Exame laboratorial: ${labAnalyteLabel(item.analyte)} (${labValueLabel(item.value, item.unit)})`,
    })),
  ];
  const [selected, setSelected] = useState<{
    entityType: RevisionEntityType;
    entityId: string;
    label: string;
  }>(summaryOption);
  const active =
    options.find(
      (option) =>
        option.entityType === selected?.entityType && option.entityId === selected.entityId,
    ) ?? summaryOption;

  return (
    <Panel>
      <SectionHeader
        title="Revisões clínicas"
        description="Histórico completo de alterações registradas neste prontuário."
      />
      <Field label="Registro">
        <Select
          value={`${active.entityType}:${active.entityId}`}
          onChange={(event) => {
            const [entityType, entityId] = event.target.value.split(":");
            const option = options.find(
              (item) => item.entityType === entityType && item.entityId === entityId,
            );
            if (option) {
              setSelected(option);
            }
          }}
        >
          {options.map((option) => (
            <option
              key={`${option.entityType}:${option.entityId}`}
              value={`${option.entityType}:${option.entityId}`}
            >
              {option.label}
            </option>
          ))}
        </Select>
      </Field>
      <RevisionHistory
        entityType={active.entityType}
        entityId={active.entityId}
        title="Histórico do registro selecionado"
      />
    </Panel>
  );
}
