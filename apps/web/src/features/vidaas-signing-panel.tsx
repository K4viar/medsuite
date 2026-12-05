import { useState } from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Schema } from "effect";
import { requestJson, type RpcMethod, type RpcRequestInput } from "@medsuite/client-runtime/rpc";
import { TransportError } from "@medsuite/contracts/errors";
import {
  clinicalSigningStatus,
  clinicalSigningPrepared,
  clinicalSigningAuthorization,
  clinicalSigningCompleted,
  type SigningSourceKind,
} from "@medsuite/contracts/patient-document";
import { clientRuntime } from "../connection/runtime";
import { getActiveApiBaseUrl } from "../lib/api/client";
import { queryKeys } from "../lib/api";
import { Button, Field } from "../components/ui/primitives";
import { fileToBase64 } from "./patient-detail/helpers";

async function request<S extends Schema.Decoder<unknown>>(
  schema: S,
  path: string,
  method: RpcMethod,
  input?: RpcRequestInput,
): Promise<S["Type"]> {
  const base = getActiveApiBaseUrl(),
    epoch = clientRuntime.http.accessEpoch();
  if (epoch === null) throw new TransportError({ status: 401, message: "Sessão expirada." });
  const result = await requestJson(
    base,
    path.split("/"),
    method,
    input,
    clientRuntime.http.fetch,
    undefined,
    clientRuntime.http.run,
  );
  if (epoch !== clientRuntime.http.accessEpoch() || base !== getActiveApiBaseUrl())
    throw new TransportError({ status: 409, message: "O acesso ao prontuário mudou." });
  return Schema.decodeUnknownSync(schema)(result);
}
type State =
  | { stage: "new" }
  | { stage: "prepared"; id: string; expiresAt: string }
  | { stage: "authorized"; id: string; expiresAt: string; url: string }
  | { stage: "complete"; documentId: string; sha256: string };
export function VidaasSigningPanel({
  kind,
  sourceId,
  updatedAt,
  patientId,
}: {
  kind: SigningSourceKind;
  sourceId: string;
  updatedAt: string;
  patientId: string;
}) {
  const queryClient = useQueryClient();
  const [state, setState] = useState<State>({ stage: "new" });
  const [file, setFile] = useState<File | null>(null);
  const [reviewed, setReviewed] = useState(false);
  const [credential, setCredential] = useState("");
  const status = useQuery({
    queryKey: [...queryKeys.patientDocuments(patientId), "vidaas-status", sourceId],
    queryFn: () => request(clinicalSigningStatus, "api/vidaas/status", "$get"),
    retry: false,
    staleTime: 0,
  });
  const task = useMutation({
    mutationFn: async (action: "prepare" | "begin" | "finish" | "cancel"): Promise<State> => {
      if (action === "prepare" && file) {
        if (file.size > 9 * 1024 * 1024) throw new Error("Selecione um PDF estático de até 9 MiB.");
        const result = await request(clinicalSigningPrepared, "api/vidaas/prepare", "$post", {
          json: {
            kind,
            sourceId,
            expectedUpdatedAt: updatedAt,
            pdfBase64: await fileToBase64(file),
          },
        });
        return { stage: "prepared", id: result.attemptId, expiresAt: result.expiresAt };
      }
      if (state.stage === "new" || state.stage === "complete")
        throw new Error("Operação indisponível.");
      const path = "api/vidaas/attempts/:id";
      if (action === "cancel") {
        await request(Schema.Struct({ cancelled: Schema.Boolean }), path, "$delete", {
          param: { id: state.id },
        });
        return { stage: "new" };
      }
      if (action === "begin" && state.stage === "prepared" && reviewed) {
        const result = await request(clinicalSigningAuthorization, path + "/begin", "$post", {
          param: { id: state.id },
          json: { reviewed: true },
        });
        return {
          stage: "authorized",
          id: state.id,
          expiresAt: state.expiresAt,
          url: result.authorizationUrl,
        };
      }
      if (action === "finish" && state.stage === "authorized") {
        const result = await request(clinicalSigningCompleted, path + "/finish", "$post", {
          param: { id: state.id },
          json: { credentialId: credential.trim() },
        });
        return { stage: "complete", ...result };
      }
      throw new Error("Operação indisponível.");
    },
    onSuccess: async (next) => {
      setState(next);
      setCredential("");
      setFile(null);
      setReviewed(false);
      if (next.stage === "complete")
        await queryClient.invalidateQueries({ queryKey: queryKeys.patientDocuments(patientId) });
    },
    onError: () => {
      setCredential("");
    },
  });
  if (!status.data?.available) return null;
  return (
    <section className="no-print my-3 grid gap-3 rounded-lg border border-clinical-border p-3 text-sm text-clinical-text">
      <h3 className="font-semibold">Assinatura digital VIDaaS · ICP-Brasil</h3>
      {state.stage === "new" && (
        <>
          <p>
            Selecione o PDF final sem assinatura. Compare o conteúdo com a versão atual do
            prontuário antes de autorizar. O arquivo não é enviado à Valid; apenas o resumo
            criptográfico.
          </p>
          <Field label="PDF final">
            <input
              type="file"
              accept="application/pdf,.pdf"
              disabled={task.isPending}
              onChange={(e) => setFile(e.target.files?.[0] ?? null)}
            />
          </Field>
          <Button disabled={!file || task.isPending} onClick={() => task.mutate("prepare")}>
            Preparar assinatura
          </Button>
        </>
      )}
      {state.stage === "prepared" && (
        <>
          <a
            className="underline"
            href={getActiveApiBaseUrl() + "/api/vidaas/attempts/" + state.id + "/preview"}
            download
          >
            Baixar PDF exato para revisão
          </a>
          <label className="flex items-start gap-2">
            <input
              type="checkbox"
              checked={reviewed}
              onChange={(e) => setReviewed(e.target.checked)}
            />
            <span>
              Conferi todas as páginas, o paciente, os dados clínicos e a versão; autorizo a
              assinatura deste arquivo.
            </span>
          </label>
          <Button disabled={!reviewed || task.isPending} onClick={() => task.mutate("begin")}>
            Solicitar autorização VIDaaS
          </Button>
        </>
      )}
      {state.stage === "authorized" && (
        <>
          <a className="underline" href={state.url} target="_blank" rel="noopener noreferrer">
            Abrir autorização oficial VIDaaS
          </a>
          <p>
            Autorize no VIDaaS e cole o identificador de credencial retornado pelo callback
            cadastrado. Não informe senha ou PIN.
          </p>
          <Field label="Identificador de credencial">
            <input
              className="rounded border border-clinical-border p-2"
              type="password"
              autoComplete="off"
              value={credential}
              onChange={(e) => setCredential(e.target.value)}
            />
          </Field>
          <Button
            disabled={!/^[A-Za-z0-9_-]{1,200}$/u.test(credential.trim()) || task.isPending}
            onClick={() => task.mutate("finish")}
          >
            Assinar e arquivar PDF
          </Button>
        </>
      )}
      {(state.stage === "prepared" || state.stage === "authorized") && (
        <>
          <p className="text-xs text-clinical-muted">
            Expira às {new Date(state.expiresAt).toLocaleTimeString("pt-BR")}.
          </p>
          <Button
            variant="secondary"
            disabled={task.isPending}
            onClick={() => task.mutate("cancel")}
          >
            Cancelar
          </Button>
        </>
      )}
      {state.stage === "complete" && (
        <>
          <p>PDF assinado, verificado e arquivado com a evidência de validação.</p>
          <a
            className="underline"
            href={getActiveApiBaseUrl() + "/api/patient-documents/" + state.documentId + "/file"}
          >
            Baixar documento assinado
          </a>
          <p className="break-all text-xs">SHA-256: {state.sha256}</p>
        </>
      )}
      {task.isPending && <output>Processando assinatura…</output>}
      {task.error && (
        <div role="alert">
          <p>{task.error.message}</p>
          <Button
            variant="secondary"
            disabled={task.isPending}
            onClick={() => {
              setState({ stage: "new" });
              setReviewed(false);
              setFile(null);
              task.reset();
            }}
          >
            Reiniciar
          </Button>
        </div>
      )}
    </section>
  );
}
