import { useRef, useState } from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import type { NativeBackupPolicy, NativeJobSummary } from "@medsuite/contracts/vault-jobs";
import { nativeRestoreUploadMaxBytes } from "@medsuite/contracts/vault-jobs";
import { newId } from "@medsuite/shared/ids";
import { Button, Field, Input, Panel } from "../components/ui/primitives";
import { nativeBackups } from "../lib/api/native-backups";
import { queryKeys } from "../lib/api/query-keys";

type PreflightSource =
  | { kind: "upload"; uploadId: string }
  | { kind: "artifact"; artifactId: string }
  | { kind: "path"; path: string };
type RestoreSource = PreflightSource | { kind: "file"; file: File } | { kind: "empty" };
type RestoreDraft =
  | { kind: "select"; source: RestoreSource }
  | { kind: "preflight"; source: PreflightSource; jobId: string; confirmation: string };

export function NativeBackupPanel() {
  const client = useQueryClient();
  const policy = useQuery({
    queryKey: queryKeys.backupPolicy,
    queryFn: nativeBackups.policy,
    refetchOnWindowFocus: false,
  });
  const jobs = useQuery({
    queryKey: queryKeys.jobs,
    queryFn: nativeBackups.jobs,
    refetchInterval: 1500,
  });
  const [draft, setDraft] = useState<RestoreDraft>({ kind: "select", source: { kind: "empty" } });
  const [passphrase, setPassphrase] = useState("");
  const fileInput = useRef<HTMLInputElement>(null);
  const { source } = draft;
  const selectSource = (sourceLocal: RestoreSource) => {
    setDraft({ kind: "select", source: sourceLocal });
    if (sourceLocal.kind !== "file" && fileInput.current) fileInput.current.value = "";
  };
  const refresh = () => client.invalidateQueries({ queryKey: queryKeys.jobs });
  const create = useMutation({
    mutationFn: () => nativeBackups.create(newId()),
    onSuccess: refresh,
  });
  const upload = useMutation({
    mutationFn: async (file: File) => {
      if (file.size > nativeRestoreUploadMaxBytes)
        throw new Error("Envie até 64 MiB ou selecione uma cópia já disponível no servidor.");
      return nativeBackups.upload(file);
    },
    onSuccess: ({ uploadId }) => selectSource({ kind: "upload", uploadId }),
  });
  const preflight = useMutation({
    mutationFn: (sourceLocal2: PreflightSource) =>
      nativeBackups.preflight({
        requestId: newId(),
        ...(sourceLocal2.kind === "path"
          ? { sourcePath: sourceLocal2.path.trim() }
          : sourceLocal2.kind === "artifact"
            ? { artifactId: sourceLocal2.artifactId }
            : { uploadId: sourceLocal2.uploadId }),
        passphrase,
      }),
    onSuccess: ({ jobId }, sourceLocal3) => {
      setDraft({ kind: "preflight", source: sourceLocal3, jobId, confirmation: "" });
      void refresh();
    },
    onSettled: () => setPassphrase(""),
  });
  const selected =
    draft.kind === "preflight" ? jobs.data?.jobs.find((job) => job.id === draft.jobId) : undefined;
  const preview =
    selected?.status === "succeeded" && selected.result?.type === "preflight"
      ? selected.result
      : null;
  const apply = useMutation({
    mutationFn: (preflightId: string) =>
      nativeBackups.apply({
        requestId: newId(),
        preflightId,
        passphrase,
        confirmation: "RESTAURAR",
      }),
    onSuccess: refresh,
    onSettled: () => {
      setPassphrase("");
      setDraft((current) =>
        current.kind === "preflight" ? { ...current, confirmation: "" } : current,
      );
    },
  });
  const discard = useMutation({
    mutationFn: nativeBackups.discard,
    onSuccess: () => {
      selectSource({ kind: "empty" });
      setPassphrase("");
    },
  });
  const restoreBusy =
    upload.isPending || preflight.isPending || apply.isPending || discard.isPending;
  const preflightRunning = selected?.status === "queued" || selected?.status === "running";
  const preflightSource =
    source.kind === "upload" ||
    source.kind === "artifact" ||
    (source.kind === "path" && policy.data?.canUseLocalPaths && source.path.trim().length > 0)
      ? source
      : null;
  const failure =
    create.error ??
    upload.error ??
    preflight.error ??
    apply.error ??
    discard.error ??
    jobs.error ??
    policy.error;
  return (
    <div className="grid gap-6">
      <Panel>
        <h2 className="text-lg font-semibold">Cofre e cópias de segurança</h2>
        <p className="mt-2 text-sm text-clinical-muted">
          O arquivo .pepvault contém histórico, documentos e contas protegidos por criptografia. A
          cópia é verificada antes da publicação. Guarde também a senha de recuperação fora deste
          computador.
        </p>
        <div className="mt-4 flex flex-wrap gap-2">
          <Button onClick={() => create.mutate()} disabled={create.isPending}>
            Criar cópia criptografada
          </Button>
          <Button variant="secondary" onClick={() => discard.mutate()} disabled={restoreBusy}>
            Descartar minhas prévias pendentes
          </Button>
        </div>
        {failure ? (
          <p role="alert" className="mt-3 text-sm text-clinical-danger-ink">
            {failure.message}
          </p>
        ) : null}
        <ul className="mt-4 grid gap-3">
          {jobs.data?.jobs.slice(0, 8).map((job) => (
            <JobRow
              key={job.id}
              job={job}
              restoreBusy={restoreBusy}
              onRestore={(artifactId) => {
                selectSource({ kind: "artifact", artifactId });
                setPassphrase("");
              }}
            />
          ))}
        </ul>
      </Panel>
      <Panel>
        <h2 className="text-lg font-semibold">Restaurar uma cópia</h2>
        <p className="mt-2 text-sm text-clinical-muted">
          A prévia não substitui registros. A aplicação exige confirmação, preserva uma cópia local
          do estado atual e encerra todas as sessões. Cópias automáticas ficam pausadas até nova
          configuração.
        </p>
        <div className="mt-4 grid gap-4">
          <p className="text-sm text-clinical-muted">
            O envio pelo navegador aceita até 64 MiB. Para cópias maiores disponíveis no servidor,
            escolha “Usar na restauração” na lista de cópias.
          </p>
          <Field label="Arquivo de recuperação (.pepvault)">
            <input
              ref={fileInput}
              type="file"
              accept=".pepvault"
              disabled={restoreBusy}
              onChange={(event) => {
                const file = event.target.files?.[0];
                selectSource(file ? { kind: "file", file } : { kind: "empty" });
                setPassphrase("");
              }}
            />
          </Field>
          <Button
            variant="secondary"
            disabled={source.kind !== "file" || restoreBusy}
            onClick={() => {
              if (source.kind === "file") upload.mutate(source.file);
            }}
          >
            Enviar arquivo criptografado
          </Button>
          {source.kind === "upload" ? (
            <output className="block text-sm text-clinical-success-ink">
              Arquivo recebido em área temporária criptografada.
            </output>
          ) : null}
          {source.kind === "artifact" ? (
            <output className="block text-sm text-clinical-success-ink">
              Cópia do servidor selecionada para restauração.
            </output>
          ) : null}
          {policy.data?.canUseLocalPaths ? (
            <Field label="Ou caminho do arquivo no computador servidor">
              <Input
                value={source.kind === "path" ? source.path : ""}
                disabled={restoreBusy}
                onChange={(event) => {
                  selectSource({ kind: "path", path: event.target.value });
                  if (source.kind !== "path" || draft.kind === "preflight") setPassphrase("");
                }}
                placeholder="Caminho completo de uma cópia .pepvault"
              />
            </Field>
          ) : null}
          <Field
            label={preview ? "Digite novamente a senha da cópia" : "Senha de recuperação da cópia"}
          >
            <Input
              type="password"
              autoComplete="off"
              minLength={12}
              maxLength={1024}
              disabled={restoreBusy}
              value={passphrase}
              onChange={(event) => setPassphrase(event.target.value)}
            />
          </Field>
          {!preview ? (
            <Button
              disabled={
                restoreBusy || preflightRunning || passphrase.length < 12 || !preflightSource
              }
              onClick={() => {
                if (preflightSource) preflight.mutate(preflightSource);
              }}
            >
              Validar cópia antes de restaurar
            </Button>
          ) : null}
          {preflightRunning ? (
            <output className="block">
              {selected.progress?.message ?? "Validando arquivo..."}
            </output>
          ) : null}
          {selected?.status === "failed" ? (
            <p role="alert" className="text-sm text-clinical-danger-ink">
              A cópia não pôde ser validada. Confira o arquivo e a senha; nenhum registro clínico
              foi substituído.
            </p>
          ) : null}
          {preview && draft.kind === "preflight" ? (
            <div className="grid gap-3 rounded-lg border border-clinical-warning/35 bg-clinical-warning-surface text-clinical-warning-ink p-4">
              <p className="font-medium">
                Prévia validada: {preview.facts} fatos e {preview.projections} projeções.
              </p>
              <p className="text-sm">
                {preview.sameVault
                  ? "A cópia pertence a este cofre."
                  : "Atenção: a cópia pertence a outro cofre."}{" "}
                {preview.olderSnapshot
                  ? "Há atividade mais recente no cofre atual; ela ficará preservada na cópia de segurança."
                  : ""}
              </p>
              <Field label="Digite RESTAURAR para confirmar">
                <Input
                  autoComplete="off"
                  value={draft.confirmation}
                  disabled={restoreBusy}
                  onChange={(event) => setDraft({ ...draft, confirmation: event.target.value })}
                />
              </Field>
              <Button
                disabled={
                  draft.confirmation !== "RESTAURAR" || passphrase.length < 12 || restoreBusy
                }
                onClick={() => apply.mutate(preview.preflightId)}
              >
                Restaurar cópia validada
              </Button>
            </div>
          ) : null}
        </div>
      </Panel>
      {policy.data ? (
        <BackupPolicyForm
          key={policy.data.policy.updatedAt}
          policy={policy.data.policy}
          local={policy.data.canUseLocalPaths}
        />
      ) : null}
    </div>
  );
}
function JobRow({
  job,
  restoreBusy,
  onRestore,
}: {
  job: NativeJobSummary;
  restoreBusy: boolean;
  onRestore: (artifactId: string) => void;
}) {
  const labels = {
    "vault.snapshot.create": "Cópia criptografada",
    "vault.restore.preflight": "Prévia de restauração",
    "vault.restore.apply": "Restauração",
  };
  const status = {
    queued: "Na fila",
    running: "Em andamento",
    succeeded: "Concluído",
    failed: "Falhou",
    cancelled: "Interrompido",
  };
  const artifact =
    job.result?.type === "snapshot"
      ? job.result.artifactId
      : job.result?.type === "restore"
        ? job.result.safetyArtifactId
        : null;
  return (
    <li className="rounded-lg border border-clinical-border p-3 text-sm">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <span>
          {labels[job.type]} · {status[job.status]}
        </span>
        {artifact ? (
          <div className="flex flex-wrap items-center gap-3">
            <a
              className="font-medium text-clinical-primary underline"
              href={nativeBackups.downloadUrl(artifact)}
            >
              {job.result?.type === "restore"
                ? "Baixar cópia anterior preservada"
                : "Baixar .pepvault"}
            </a>
            <Button variant="secondary" onClick={() => onRestore(artifact)} disabled={restoreBusy}>
              Usar na restauração
            </Button>
          </div>
        ) : null}
      </div>
      {job.progress?.message ? (
        <p className="mt-1 text-clinical-muted">{job.progress.message}</p>
      ) : null}
      {job.error ? (
        <p role="alert" className="mt-1 text-clinical-danger-ink">
          {job.error}
        </p>
      ) : null}
      {job.result?.type === "snapshot" ? (
        <p className="mt-1 break-all font-mono text-xs text-clinical-muted">
          SHA-256: {job.result.sha256}
        </p>
      ) : null}
    </li>
  );
}
function BackupPolicyForm({ policy, local }: { policy: NativeBackupPolicy; local: boolean }) {
  const client = useQueryClient();
  const [enabled, setEnabled] = useState(policy.enabled),
    [interval, setInterval] = useState(String(policy.intervalMinutes)),
    [directory, setDirectory] = useState(policy.directory);
  const mutation = useMutation({
    mutationFn: () =>
      nativeBackups.setPolicy({
        enabled,
        intervalMinutes: Number(interval),
        ...(local ? { directory } : {}),
      }),
    onSuccess: () => client.invalidateQueries({ queryKey: queryKeys.backupPolicy }),
  });
  return (
    <Panel>
      <h2 className="text-lg font-semibold">Cópias automáticas</h2>
      <p className="mt-2 text-sm text-clinical-muted">
        Executadas apenas enquanto o cofre estiver aberto, sem senha em arquivo de ambiente. A pasta
        ativa do cofre não deve ser sincronizada; sincronize somente cópias publicadas.
      </p>
      <form
        className="mt-4 grid gap-4"
        onSubmit={(event) => {
          event.preventDefault();
          mutation.mutate();
        }}
      >
        <label className="flex items-center gap-2 text-sm">
          <input
            type="checkbox"
            checked={enabled}
            onChange={(event) => setEnabled(event.target.checked)}
          />
          Ativar cópias automáticas
        </label>
        <Field label="Intervalo entre cópias (minutos)">
          <Input
            type="number"
            min={5}
            max={10080}
            required
            value={interval}
            onChange={(event) => setInterval(event.target.value)}
          />
        </Field>
        <Field label="Pasta das cópias no servidor">
          <Input
            value={directory}
            disabled={!local}
            onChange={(event) => setDirectory(event.target.value)}
          />
        </Field>
        {mutation.error ? (
          <p role="alert" className="text-sm text-clinical-danger-ink">
            {mutation.error.message}
          </p>
        ) : null}
        <Button
          type="submit"
          disabled={mutation.isPending || Number(interval) < 5 || Number(interval) > 10080}
        >
          Salvar rotina de cópias
        </Button>
      </form>
    </Panel>
  );
}
