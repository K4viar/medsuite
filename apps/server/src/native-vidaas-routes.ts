import { randomUUID } from "node:crypto";
import type { Context, Hono } from "hono";
import { Schema } from "effect";
import { AppError } from "@medsuite/shared/errors";
import {
  prepareClinicalSigningInput,
  type SigningSourceKind,
} from "@medsuite/contracts/patient-document";
import { readVaultSession } from "@medsuite/server-runtime/native-auth";
import type { NativeClinicalRepository } from "@medsuite/server-runtime/native-clinical";
import { VidaasSigningAttempt } from "@medsuite/vault-crypto/vidaas";
import {
  prepareClinicalPdf,
  extractClinicalPdfSignature,
} from "@medsuite/vault-crypto/clinical-pdf";
import type { NativeClinicalRunner } from "./native-clinical-routes";
import { readVidaasConfiguration, type VidaasConfiguration } from "./native-vidaas-config";

type Prepared = Awaited<ReturnType<typeof prepareClinicalPdf>>;
function authority(r: NativeClinicalRepository, c: Context, config: VidaasConfiguration | null) {
  const active = readVaultSession(r.context.vault, c.req.raw.headers);
  if (!active || active.user.id !== r.context.actor.id) throw new AppError("Sessão expirada.", 401);
  const vaultId = r.context.vault.vaultId,
    deviceId = r.context.vault.deviceId;
  const binding = config?.physicians.find(
    (p) => p.vaultId === vaultId && p.userId === active.user.id && p.crm === active.user.crm,
  );
  return {
    sessionId: active.sessionId,
    userId: active.user.id,
    name: active.user.name,
    vaultId,
    deviceId,
    binding,
  };
}
function source(
  r: NativeClinicalRepository,
  kind: SigningSourceKind,
  id: string,
  updatedAt: string,
) {
  const record = r.context.require(kind, id);
  const entity = record.entity;
  if (entity.updatedAt !== updatedAt) throw new AppError("A versão do documento mudou.", 409);
  if (
    record.actor.id !== r.context.actor.id ||
    ("contentJson" in entity && entity.certification?.approvedByUserId !== r.context.actor.id)
  )
    throw new AppError("A versão deve estar aprovada pelo médico signatário.", 403);
  const patient = r.context.patient(entity.patientId);
  const existing = r.context
    .list("patientDocument", entity.patientId)
    .find(
      (d) =>
        d.entity.signedPdf?.sourceId === id &&
        d.entity.signedPdf.sourceHead === record.revision.head,
    );
  if (existing) throw new AppError("Esta versão já possui um PDF assinado.", 409);
  return {
    patientId: entity.patientId,
    consultationId: entity.consultationId,
    head: record.revision.head,
    patientHead: patient.revision.head,
  };
}
type Snapshot = ReturnType<typeof source>;
type Owner = ReturnType<typeof authority>;
type Attempt = {
  id: string;
  owner: Owner;
  kind: SigningSourceKind;
  sourceId: string;
  updatedAt: string;
  snapshot: Snapshot;
  prepared: Prepared | null;
  provider: VidaasSigningAttempt | null;
  phase: "preparing" | "prepared" | "authorizing" | "authorized" | "signing";
  expires: number;
  timer: ReturnType<typeof setTimeout>;
  channel: string;
  callback: string;
};

export function registerNativeVidaasRoutes(
  app: Hono,
  run: NativeClinicalRunner,
  readConfig = readVidaasConfiguration,
): void {
  const attempts = new Map<string, Attempt>();
  const remove = (attempt: Attempt) => {
    attempts.delete(attempt.id);
    clearTimeout(attempt.timer);
    attempt.provider?.clear();
    attempt.prepared?.clear();
  };
  const check = (
    r: NativeClinicalRepository,
    c: Context,
    attempt: Attempt,
    config: VidaasConfiguration | null,
  ) => {
    const current = authority(r, c, config);
    const original = attempt.owner;
    if (
      current.sessionId !== original.sessionId ||
      current.vaultId !== original.vaultId ||
      current.deviceId !== original.deviceId ||
      current.userId !== original.userId
    )
      throw new AppError("Operação não encontrada.", 404);
    if (!attempts.has(attempt.id) || Date.now() >= attempt.expires)
      throw new AppError("Autorização expirada.", 409);
    if (
      !config ||
      config.channel !== attempt.channel ||
      config.callbackUri !== attempt.callback ||
      !current.binding ||
      current.binding.cpf !== original.binding?.cpf ||
      current.binding.crm !== original.binding?.crm ||
      current.name !== original.name
    )
      throw new AppError("A configuração de assinatura mudou.", 409);
    const latest = source(r, attempt.kind, attempt.sourceId, attempt.updatedAt);
    if (
      latest.head !== attempt.snapshot.head ||
      latest.patientHead !== attempt.snapshot.patientHead
    )
      throw new AppError("O documento ou cadastro do paciente mudou.", 409);
    return current;
  };
  const find = (c: Context) => {
    const attempt = attempts.get(c.req.param("id") ?? "");
    if (!attempt) throw new AppError("Operação não encontrada ou expirada.", 404);
    return attempt;
  };
  app.get("/api/vidaas/status", async (c) => {
    const config = readConfig();
    return c.json(
      await run(c, "clinical:write", (r) => ({
        available: Boolean(authority(r, c, config).binding),
      })),
    );
  });
  app.post("/api/vidaas/prepare", async (c) => {
    const input = Schema.decodeUnknownSync(prepareClinicalSigningInput)(await c.req.json());
    const config = readConfig();
    const { owner, snapshot } = await run(c, "clinical:write", (r) => ({
      owner: authority(r, c, config),
      snapshot: source(r, input.kind, input.sourceId, input.expectedUpdatedAt),
    }));
    if (!config || !owner.binding)
      throw new AppError("VIDaaS não configurado para este médico.", 503);
    if (
      attempts.size >= 8 ||
      [...attempts.values()].some((a) => a.owner.sessionId === owner.sessionId)
    )
      throw new AppError("Conclua ou cancele a assinatura anterior.", 409);
    const bytes = Buffer.from(input.pdfBase64, "base64");
    if (bytes.toString("base64") !== input.pdfBase64) throw new AppError("PDF inválido.", 400);
    const id = randomUUID(),
      expires = Date.now() + 5 * 60_000;
    const timer = setTimeout(() => {
      const pending = attempts.get(id);
      if (pending) remove(pending);
    }, expires - Date.now());
    timer.unref();
    const attempt: Attempt = {
      id,
      owner,
      kind: input.kind,
      sourceId: input.sourceId,
      updatedAt: input.expectedUpdatedAt,
      snapshot,
      prepared: null,
      provider: null,
      phase: "preparing",
      expires,
      timer,
      channel: config.channel,
      callback: config.callbackUri,
    };
    attempts.set(id, attempt);
    try {
      attempt.prepared = await prepareClinicalPdf(bytes, owner.name);
      await run(c, "clinical:write", (r) => check(r, c, attempt, readConfig()));
      attempt.phase = "prepared";
      return c.json({ attemptId: id, expiresAt: new Date(expires).toISOString() }, 201);
    } catch {
      remove(attempt);
      throw new AppError("Não foi possível preparar este PDF estático ou a versão mudou.", 400);
    } finally {
      bytes.fill(0);
    }
  });
  app.get("/api/vidaas/attempts/:id/preview", async (c) => {
    const a = find(c);
    await run(c, "clinical:write", (r) => check(r, c, a, readConfig()));
    if (a.phase !== "prepared" || !a.prepared) throw new AppError("Prévia indisponível.", 409);
    return new Response(Uint8Array.from(a.prepared.pdf), {
      headers: {
        "Content-Type": "application/octet-stream",
        "Content-Disposition": 'attachment; filename="revisar.pdf"',
        "Cache-Control": "no-store",
        "X-Content-Type-Options": "nosniff",
      },
    });
  });
  app.post("/api/vidaas/attempts/:id/begin", async (c) => {
    const a = find(c),
      config = readConfig();
    Schema.decodeUnknownSync(Schema.Struct({ reviewed: Schema.Literal(true) }))(await c.req.json());
    const current = await run(c, "clinical:write", (r) => check(r, c, a, config));
    if (a.phase !== "prepared" || !a.prepared || !config || !current.binding)
      throw new AppError("Autorização indisponível.", 409);
    a.phase = "authorizing";
    try {
      a.provider = new VidaasSigningAttempt({
        channel: config.channel,
        callbackUri: config.callbackUri,
        physicianCpf: current.binding.cpf,
        content: a.prepared.content,
        ...(config.fetcher ? { fetcher: config.fetcher } : {}),
      });
      const authorizationUrl = await a.provider.begin();
      await run(c, "clinical:write", (r) => check(r, c, a, readConfig()));
      a.phase = "authorized";
      return c.json({ authorizationUrl });
    } catch {
      remove(a);
      throw new AppError("Não foi possível iniciar a autorização VIDaaS.", 502);
    }
  });
  app.post("/api/vidaas/attempts/:id/finish", async (c) => {
    const a = find(c),
      config = readConfig();
    const { credentialId } = Schema.decodeUnknownSync(
      Schema.Struct({
        credentialId: Schema.String.check(Schema.isPattern(/^[A-Za-z0-9_-]{1,200}$/u)),
      }),
    )(await c.req.json());
    await run(c, "clinical:write", (r) => check(r, c, a, config));
    if (a.phase !== "authorized" || !a.provider || !a.prepared || !config)
      throw new AppError("Autorização indisponível.", 409);
    a.phase = "signing";
    let pdf: Buffer | undefined;
    try {
      const result = await a.provider.finishPades(credentialId, config.trust);
      pdf = a.prepared.embed(result.cms);
      const parsed = await extractClinicalPdfSignature(pdf);
      if (
        !parsed.content.equals(a.prepared.content) ||
        !parsed.cms.equals(result.cms) ||
        result.contentSha256 !== a.prepared.contentSha256
      )
        throw new Error("PDF mismatch");
      const signedPdf = pdf;
      return c.json(
        await run(c, "clinical:write", (r) => {
          const current = check(r, c, a, readConfig());
          const common = {
            patientId: a.snapshot.patientId,
            consultationId: a.snapshot.consultationId,
            notes: "",
            resultText: "",
          };
          const evidence = Buffer.from(
            JSON.stringify({
              version: 1,
              provider: "vidaas",
              policyOid: result.policyOid,
              sourceId: a.sourceId,
              sourceKind: a.kind,
              sourceHead: a.snapshot.head,
              patientHead: a.snapshot.patientHead,
              sourceSha256: a.prepared!.sourceSha256,
              pdfSha256: parsed.sha256,
              contentSha256: result.contentSha256,
              certificateSha256: result.certificateSha256,
              verifiedAt: result.verifiedAt,
              signatureId: result.signatureId,
              ...result.evidence,
            }),
            "utf8",
          );
          try {
            const archived = r.documents.createArchive({
              ...common,
              documentType: "other",
              title: "Evidência de validação de assinatura ICP-Brasil",
              fileName: "evidencia-assinatura.txt",
              mimeType: "text/plain",
              sizeBytes: evidence.length,
              contentBase64: evidence.toString("base64"),
            });
            const document = r.documents.createArchive(
              {
                ...common,
                documentType: "pdf",
                title: "Documento clínico assinado ICP-Brasil",
                fileName: "documento-assinado.pdf",
                mimeType: "application/pdf",
                sizeBytes: signedPdf.length,
                contentBase64: signedPdf.toString("base64"),
              },
              {
                provider: "vidaas",
                policyOid: result.policyOid,
                sourceKind: a.kind,
                sourceId: a.sourceId,
                sourceHead: a.snapshot.head,
                patientHead: a.snapshot.patientHead,
                sha256: parsed.sha256,
                contentSha256: result.contentSha256,
                certificateSha256: result.certificateSha256,
                evidenceDocumentId: archived.id,
                signerUserId: current.userId,
                verifiedAt: result.verifiedAt,
              },
            );
            return { documentId: document.id, sha256: parsed.sha256 };
          } finally {
            evidence.fill(0);
          }
        }),
        201,
      );
    } catch {
      throw new AppError(
        "Assinatura não arquivada: autorização, certificado, PDF ou versão inválidos.",
        409,
      );
    } finally {
      pdf?.fill(0);
      remove(a);
    }
  });
  app.delete("/api/vidaas/attempts/:id", async (c) => {
    const a = find(c);
    await run(c, "clinical:write", (r) => {
      const current = authority(r, c, null);
      if (
        current.sessionId !== a.owner.sessionId ||
        current.vaultId !== a.owner.vaultId ||
        current.deviceId !== a.owner.deviceId ||
        current.userId !== a.owner.userId
      )
        throw new AppError("Operação não encontrada.", 404);
    });
    if (a.phase === "signing" || a.phase === "authorizing")
      throw new AppError("Operação em andamento.", 409);
    remove(a);
    return c.json({ cancelled: true });
  });
}
