import {
  ApproveLabExtractionInput,
  LabExtractionInput,
  LabExtractionProposal,
  OcrExtractionResult,
  OcrUploadInput,
  ocrMaxBytes,
} from "@medsuite/contracts/ai/ocr";
import { VersionedEncounterLabResult } from "@medsuite/contracts/realtime/encounter-api";
import { UuidString } from "@medsuite/contracts/schema";
import {
  approveLabs,
  discardLabReview,
  labReviewScope,
  labRefinement,
  proposeLabs,
} from "@medsuite/server-runtime/lab-review";
import type { NativeRuntime } from "@medsuite/server-runtime/native-runtime";
import { NativeOcr } from "@medsuite/server-runtime/ocr";
import { AppError } from "@medsuite/shared/errors";
import { Cause, Effect, Exit, Schema } from "effect";
import type { Context, Hono } from "hono";
import type { NativeClinicalRunner } from "./native-clinical-routes";
import { decodeNativeRequest, type NativeRouteAccess } from "./native-route-access";

export function isOcrExtractionPath(path: string) {
  return (
    path === "/api/ocr/extract" || /^\/api\/patients\/[^/]+\/labs\/extract-from-file$/u.test(path)
  );
}

export function registerNativeOcrRoutes(
  app: Hono,
  runtime: NativeRuntime,
  access: NativeRouteAccess,
  run: NativeClinicalRunner,
) {
  const extract = async (c: Context, input: typeof OcrUploadInput.Type) => {
    const bytes = Buffer.from(input.contentBase64, "base64");
    try {
      if (
        !bytes.length ||
        bytes.length > ocrMaxBytes ||
        bytes.toString("base64") !== input.contentBase64
      )
        throw new AppError("Arquivo inválido ou maior que 10 MB.");
      const result = await runtime.runPromiseExit(
        Effect.flatMap(NativeOcr, (ocr) => ocr.extract(bytes, input.mediaType)),
        { signal: c.req.raw.signal },
      );
      if (Exit.isFailure(result)) throw Cause.squash(result.cause);
      return result.value;
    } finally {
      bytes.fill(0);
    }
  };

  app.post("/api/ocr/extract", async (c) => {
    const author = await access.requireAuthenticatedSession(c);
    await access.actor(c, "clinical:write");
    const input = decodeNativeRequest(OcrUploadInput, await c.req.json());
    const report = await extract(c, input);
    const current = await access.requireAuthenticatedSession(c);
    if (author.sessionId !== current.sessionId) throw new AppError("Autenticação necessária.", 401);
    await access.actor(c, "clinical:write");
    return c.json(Schema.encodeSync(OcrExtractionResult)(report));
  });

  const base = "/api/patients/:patientId/labs";
  app.post(base + "/extract-from-file", async (c) => {
    await access.actor(c, "clinical:write");
    const patientId = decodeNativeRequest(UuidString, c.req.param("patientId"));
    const input = decodeNativeRequest(LabExtractionInput, await c.req.json());
    const headers = c.req.raw.headers;
    const consultationId = input.consultationId ?? null;
    const before = await run(c, "clinical:write", (repo) =>
      labReviewScope(repo.context, headers, patientId, consultationId),
    );
    const report = await extract(c, input);
    if (c.req.raw.signal.aborted) throw new AppError("Leitura cancelada.");
    const program = input.refineLabels
      ? await run(c, "clinical:write", (repo) => {
          const current = labReviewScope(repo.context, headers, patientId, consultationId);
          repo.context.expected(current.sessionId, before.sessionId);
          repo.context.expected(current.revision, before.revision);
          return labRefinement(repo, patientId, report);
        })
      : undefined;
    const refined = program
      ? await runtime.runPromiseExit(program, { signal: c.req.raw.signal })
      : undefined;
    if (refined && Exit.isFailure(refined)) throw Cause.squash(refined.cause);
    const proposal = await run(c, "clinical:write", (repo) =>
      proposeLabs(
        repo.context,
        headers,
        patientId,
        consultationId,
        report,
        before,
        input,
        refined?.value,
      ),
    );
    return c.json(Schema.encodeSync(LabExtractionProposal)(proposal));
  });

  const proposal = base + "/proposals/:proposalId";
  app.post(proposal + "/approve", async (c) => {
    await access.actor(c, "clinical:write");
    const patientId = decodeNativeRequest(UuidString, c.req.param("patientId"));
    const proposalId = decodeNativeRequest(UuidString, c.req.param("proposalId"));
    const input = decodeNativeRequest(ApproveLabExtractionInput, await c.req.json());
    const { labs, release } = await run(c, "clinical:write", (repo) =>
      approveLabs(repo, c.req.raw.headers, patientId, proposalId, input),
    );
    release();
    return c.json(Schema.encodeSync(Schema.Array(VersionedEncounterLabResult))(labs), 201);
  });
  app.delete(proposal, async (c) => {
    const patientId = decodeNativeRequest(UuidString, c.req.param("patientId"));
    const proposalId = decodeNativeRequest(UuidString, c.req.param("proposalId"));
    await run(c, "clinical:write", (repo) =>
      discardLabReview(repo.context, c.req.raw.headers, patientId, proposalId),
    );
    return c.json({ deleted: true });
  });
}
