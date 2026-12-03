import { Schema } from "effect";
import { AudioStreamId, CalculatorId, ProposalId } from "./ids";

const message = Schema.String;
const cause = Schema.optional(Schema.Unknown);

export class ConfigError extends Schema.TaggedError<ConfigError>()("ConfigError", {
  message,
  cause,
}) {}

export class DatabaseError extends Schema.TaggedError<DatabaseError>()("DatabaseError", {
  message,
  cause,
}) {}

export class AuthError extends Schema.TaggedError<AuthError>()("AuthError", {
  message,
  code: Schema.Literals(["UNAUTHENTICATED", "FORBIDDEN", "SESSION_EXPIRED", "LOGIN_LOCKED"]),
  cause,
}) {}

export class ValidationError extends Schema.TaggedError<ValidationError>()("ValidationError", {
  message,
  issues: Schema.optional(Schema.Unknown),
}) {}

export class AuditError extends Schema.TaggedError<AuditError>()("AuditError", {
  message,
  cause,
}) {}

export class JobError extends Schema.TaggedError<JobError>()("JobError", {
  message,
  jobId: Schema.optional(Schema.String),
  cause,
}) {}

export class TransportError extends Schema.TaggedError<TransportError>()("TransportError", {
  message,
  status: Schema.optional(Schema.Number),
  cause,
}) {}

export class ZdrPolicyViolationError extends Schema.TaggedError<ZdrPolicyViolationError>()(
  "ZdrPolicyViolationError",
  { message },
) {}

export class CalculatorDomainError extends Schema.TaggedError<CalculatorDomainError>()(
  "CalculatorDomainError",
  { calculatorId: CalculatorId, message },
) {}

export class PrescriptionSafetyBlockedError extends Schema.TaggedError<PrescriptionSafetyBlockedError>()(
  "PrescriptionSafetyBlockedError",
  { proposalId: ProposalId, message },
) {}

export class AudioStreamSequenceError extends Schema.TaggedError<AudioStreamSequenceError>()(
  "AudioStreamSequenceError",
  {
    streamId: AudioStreamId,
    expectedSequence: Schema.Int.check(Schema.isGreaterThanOrEqualTo(0)),
    receivedSequence: Schema.Int.check(Schema.isGreaterThanOrEqualTo(0)),
    message,
  },
) {}
