import { useMutation } from "@tanstack/react-query";
import { Schema } from "effect";
import { useState } from "react";
import { savePatientFile } from "../../patient-files";
import { Action, Banner, Dialog, Field, Message, SelectField, SwitchRow } from "../../ui";
import type { PatientPanelProps } from "./types";

const exportKinds = [
  ["chart", "Prontuário completo"],
  ["case", "Resumo do caso"],
] as const;
const confirmationText = "EXPORTAR PRONTUARIO SEM CRIPTOGRAFIA";

export function PatientExportDialog({
  hub,
  patient,
  close,
}: Pick<PatientPanelProps, "hub" | "patient"> & { close: () => void }) {
  const [kind, setKind] = useState<"chart" | "case">("chart");
  const [purpose, setPurpose] = useState("");
  const [confirmation, setConfirmation] = useState("");
  const [acknowledged, setAcknowledged] = useState(false);
  const [feedback, setFeedback] = useState("");
  const exporting = useMutation({
    mutationFn: async () => {
      setFeedback("");
      const epoch = hub.http.accessEpoch();
      const data =
        kind === "chart"
          ? await hub.exports.exportPatientChart(patient.id, purpose.trim())
          : await hub.request(
              `/api/exports/patients/${encodeURIComponent(patient.id)}/anonymized-case`,
              Schema.Record(Schema.String, Schema.Unknown),
              {
                method: "POST",
                body: { confirmation: confirmationText },
              },
            );
      return savePatientFile(
        hub,
        {
          fileName: kind === "chart" ? `prontuario-${patient.id}.json` : "resumo-do-caso.json",
          mimeType: "application/json",
          content: JSON.stringify(data, null, 2),
        },
        epoch,
      );
    },
    onSuccess: (saved) => {
      setFeedback(
        saved
          ? "Arquivo salvo no destino escolhido."
          : "Seleção de destino cancelada. Nenhum arquivo foi salvo.",
      );
      if (saved) {
        setConfirmation("");
        setAcknowledged(false);
      }
    },
  });
  const valid =
    acknowledged &&
    confirmation === confirmationText &&
    (kind === "case" || purpose.trim().length >= 5);
  return (
    <Dialog
      title="Exportar dados do paciente"
      subtitle={patient.fullName}
      onClose={() => {
        if (!exporting.isPending) close();
      }}
    >
      <SelectField
        label="Conteúdo do arquivo"
        options={exportKinds}
        value={kind}
        disabled={exporting.isPending}
        onChange={(value) => {
          setKind(value);
          setAcknowledged(false);
          setConfirmation("");
          setFeedback("");
        }}
      />
      <Banner tone="warning">
        {kind === "chart"
          ? "O JSON inclui dados clínicos identificados, documentos e histórico sem criptografia. Escolha um destino controlado."
          : "O resumo omite identificadores diretos, mas o texto livre pode identificar o paciente. O arquivo será salvo sem criptografia; revise-o antes de compartilhar."}
      </Banner>
      {kind === "chart" && (
        <Field
          label="Finalidade auditável da exportação"
          multiline
          value={purpose}
          maxLength={500}
          editable={!exporting.isPending}
          onChangeText={setPurpose}
        />
      )}
      <SwitchRow
        label="Conferi a identidade, a finalidade e o destino"
        description="Estou ciente de que o arquivo ficará sem criptografia fora do cofre."
        value={acknowledged}
        disabled={exporting.isPending}
        onValueChange={setAcknowledged}
      />
      <Field
        label={`Digite ${confirmationText}`}
        value={confirmation}
        editable={!exporting.isPending}
        autoCapitalize="characters"
        autoCorrect={false}
        onChangeText={setConfirmation}
      />
      {exporting.error && <Message error>{exporting.error.message}</Message>}
      {feedback && <Message>{feedback}</Message>}
      <Action
        label={exporting.isPending ? "Preparando exportação…" : "Escolher destino e exportar"}
        loading={exporting.isPending}
        disabled={!valid || exporting.isPending}
        onPress={() => exporting.mutate()}
      />
      <Action secondary label="Fechar" disabled={exporting.isPending} onPress={close} />
    </Dialog>
  );
}
