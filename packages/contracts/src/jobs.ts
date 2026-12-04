import { Struct, Schema } from "effect";
import { isoDateTimeSchema } from "./shared";

const jobStatusSchema = Schema.Literals(["queued", "running", "succeeded", "failed", "cancelled"]);

export const jobProgressSchema = Schema.Struct({
  current: Schema.optional(Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0))),
  total: Schema.optional(Schema.Finite.check(Schema.isGreaterThan(0))),
  message: Schema.optional(Schema.String.check(Schema.isMinLength(1), Schema.isMaxLength(300))),
}).mapFields(Struct.map(Schema.mutableKey));

export const jobSummarySchema = Schema.Struct({
  id: Schema.String.check(Schema.isMinLength(1)),
  type: Schema.String.check(Schema.isMinLength(1)),
  status: jobStatusSchema,
  createdAt: isoDateTimeSchema,
  startedAt: Schema.optional(Schema.NullOr(isoDateTimeSchema)),
  completedAt: Schema.optional(Schema.NullOr(isoDateTimeSchema)),
  progress: Schema.optional(Schema.NullOr(jobProgressSchema)),
  error: Schema.optional(Schema.String),
}).mapFields(Struct.map(Schema.mutableKey));

export const jobListOutputSchema = Schema.Struct({
  jobs: Schema.Array(jobSummarySchema).pipe(Schema.mutable),
}).mapFields(Struct.map(Schema.mutableKey));

export const jobOutputSchema = Schema.Struct({
  job: jobSummarySchema,
}).mapFields(Struct.map(Schema.mutableKey));

export type JobStatus = Schema.Schema.Type<typeof jobStatusSchema>;
export type JobProgress = Schema.Schema.Type<typeof jobProgressSchema>;
export type JobSummary = Schema.Schema.Type<typeof jobSummarySchema>;
