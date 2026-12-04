import { Schema } from "effect";
import { DateTimeString, UuidString } from "./schema";
import { NativeActorSchema, NativeRevisionSchema } from "./native-patient";
import { jsonValueSchema } from "./shared";

const DeltaDigestSchema = Schema.String.check(Schema.isPattern(/^[a-f0-9]{64}$/u));
const Seq = Schema.Int.check(Schema.isBetween({ minimum: 1, maximum: Number.MAX_SAFE_INTEGER }));
export const DeltaExportInputSchema = Schema.Struct({
  fromDeviceSeq: Schema.optional(Seq),
  throughDeviceSeq: Schema.optional(Seq),
});
export const DeltaPreflightInputSchema = Schema.Struct({
  uploadId: UuidString,
  requestId: UuidString,
});
export const DeltaApplyInputSchema = Schema.Struct({
  preflightId: UuidString,
  sourceSha256: DeltaDigestSchema,
  requestId: UuidString,
  confirmation: Schema.Literal("APLICAR"),
});

const DeltaRangeSchema = Schema.Struct({
  sourceDeviceId: UuidString,
  fromDeviceSeq: Seq,
  throughDeviceSeq: Seq,
});
const Count = Schema.Int.check(Schema.isBetween({ minimum: 0, maximum: Number.MAX_SAFE_INTEGER }));
export const DeltaSummarySchema = Schema.Struct({
  ...DeltaRangeSchema.fields,
  sourceSha256: DeltaDigestSchema,
  imported: Count,
  cleanNew: Count,
  conflictingNew: Count,
  duplicates: Count,
  pendingReviewStreamIds: Schema.Array(UuidString).pipe(Schema.mutable),
});
export const DeltaPreflightResultSchema = Schema.Struct({
  type: Schema.Literal("delta-preflight"),
  ...DeltaSummarySchema.fields,
  preflightId: UuidString,
  expiresAt: DateTimeString,
});
export const DeltaApplyResultSchema = Schema.Struct({
  type: Schema.Literal("delta-apply"),
  ...DeltaSummarySchema.fields,
  safetyFileName: Schema.NullOr(Schema.String),
  safetySha256: Schema.NullOr(DeltaDigestSchema),
});

const DeltaStreamHead = NativeRevisionSchema.fields.head;
const DeltaResolutionReason = Schema.String.check(Schema.isMinLength(3), Schema.isMaxLength(500));
export const DeltaResolveInputSchema = Schema.Struct({
  requestId: UuidString,
  selectedHead: DeltaStreamHead,
  reviewedHeads: Schema.Array(DeltaStreamHead).check(Schema.isMinLength(2)),
  reason: DeltaResolutionReason,
  confirmation: Schema.Literal("RESOLVER"),
});
export const DeltaResolveResultSchema = Schema.Struct({
  streamId: UuidString,
  revision: NativeRevisionSchema,
});
export const DeltaResolutionFactSchema = Schema.Struct({
  actor: NativeActorSchema,
  reason: DeltaResolutionReason,
});
const DeltaReviewRevisionSchema = Schema.Struct({
  revision: NativeRevisionSchema,
  actorId: NativeActorSchema.fields.id,
  recordedAt: DateTimeString,
  deleted: Schema.Boolean,
  value: jsonValueSchema,
});
export const DeltaConflictReviewSchema = Schema.Struct({
  streamId: UuidString,
  commonAncestor: DeltaReviewRevisionSchema,
  alternatives: Schema.Array(DeltaReviewRevisionSchema),
});

export const DeltaDeviceCursorSchema = Schema.Struct({
  deviceId: UuidString,
  latestSeq: Count,
  isLocal: Schema.Boolean,
});

export const DeltaVaultStatusSchema = Schema.Struct({
  vaultId: UuidString,
  deviceId: UuidString,
  latestDeviceSeq: Count,
  devices: Schema.Array(DeltaDeviceCursorSchema),
  pendingConflictStreamIds: Schema.Array(UuidString),
});

export const DeltaJobSummarySchema = Schema.Struct({
  id: UuidString,
  type: Schema.Literals(["vault.delta.preflight", "vault.delta.apply"]),
  status: Schema.Literals(["queued", "running", "succeeded", "failed", "cancelled"]),
  createdAt: DateTimeString,
  startedAt: Schema.NullOr(DateTimeString),
  completedAt: Schema.NullOr(DateTimeString),
  progress: Schema.NullOr(
    Schema.Struct({
      current: Schema.optional(Count),
      total: Schema.optional(
        Schema.Number.check(
          Schema.isInt(),
          Schema.isBetween({ minimum: 1, maximum: Number.MAX_SAFE_INTEGER }),
        ),
      ),
      message: Schema.optional(Schema.String.check(Schema.isMinLength(1), Schema.isMaxLength(300))),
    }),
  ),
  error: Schema.optional(Schema.String.check(Schema.isMinLength(1), Schema.isMaxLength(300))),
  result: Schema.NullOr(Schema.Union([DeltaPreflightResultSchema, DeltaApplyResultSchema])),
});

export type DeltaVaultStatus = Schema.Schema.Type<typeof DeltaVaultStatusSchema>;
export type DeltaPreflightResult = Schema.Schema.Type<typeof DeltaPreflightResultSchema>;
export type DeltaApplyResult = Schema.Schema.Type<typeof DeltaApplyResultSchema>;
export type DeltaConflictReview = Schema.Schema.Type<typeof DeltaConflictReviewSchema>;
export type DeltaJobSummary = Schema.Schema.Type<typeof DeltaJobSummarySchema>;
