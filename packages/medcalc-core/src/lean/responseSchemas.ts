import { Schema } from "effect";
import { publicInstrumentDocSchema } from "../registry/documentationTypes";
import { simpleResultToneSchema } from "../shared/clinical/simpleCalculator";
import type {
  LeanCalculatorCatalogEntry,
  LeanCatalogResponse,
  LeanEngineEnvelope,
  LeanEngineInfo,
} from "./types";

const verification = Schema.Struct({
  status: Schema.Literals(["compiled-only", "partially-verified", "domain-verified"]),
  provenProperties: Schema.Array(Schema.String).pipe(Schema.mutable),
  unverifiedScope: Schema.Array(Schema.String).pipe(Schema.mutable),
});
const envelopeFields = {
  calculatorId: Schema.String,
  clinicalVersion: Schema.String,
  engineVersion: Schema.String,
};
type RawEnvelope =
  | Omit<Extract<LeanEngineEnvelope<unknown>, { ok: true }>, "engineRuntime">
  | Omit<Extract<LeanEngineEnvelope<unknown>, { ok: false }>, "engineRuntime">;

export const leanEnvelopeSchema = Schema.Union([
  Schema.Struct({
    ...envelopeFields,
    ok: Schema.Literal(true),
    verification,
    value: Schema.Unknown,
  }),
  Schema.Struct({
    ...envelopeFields,
    ok: Schema.Literal(false),
    code: Schema.String,
    reason: Schema.String,
    fieldErrors: Schema.optionalKey(Schema.Record(Schema.String, Schema.String)),
  }),
]) satisfies Schema.Decoder<RawEnvelope>;

const evidence = Schema.Struct({
  sources: Schema.Array(
    Schema.Struct({
      id: Schema.String,
      citation: Schema.String,
      url: Schema.String,
      version: Schema.String,
      artifact: Schema.optionalKey(Schema.Struct({ path: Schema.String, sha256: Schema.String })),
    }),
  ).pipe(Schema.mutable),
  claims: Schema.Array(
    Schema.Struct({
      id: Schema.String,
      kind: Schema.Literals([
        "formula",
        "domain",
        "classification",
        "recommendation",
        "implementation",
      ]),
      statement: Schema.String,
      sources: Schema.Array(
        Schema.Struct({ sourceId: Schema.String, locator: Schema.String }),
      ).pipe(Schema.mutable),
      declarations: Schema.Array(Schema.String).pipe(Schema.mutable),
      theorems: Schema.Array(Schema.String).pipe(Schema.mutable),
      support: Schema.Literals([
        "source-verified",
        "repository-documented",
        "unverified",
        "project-decision",
      ]),
      notes: Schema.String,
    }),
  ).pipe(Schema.mutable),
  publicDocs: Schema.optionalKey(Schema.Array(publicInstrumentDocSchema).pipe(Schema.mutable)),
});
const calculator = Schema.Struct({
  id: Schema.String,
  name: Schema.String,
  category: Schema.String,
  description: Schema.String,
  clinicalVersion: Schema.String,
  engineVersion: Schema.String,
  verification,
  references: Schema.Array(Schema.String).pipe(Schema.mutable),
  inputSchema: Schema.Record(Schema.String, Schema.Unknown),
  resultSchema: Schema.Record(Schema.String, Schema.Unknown),
  evidence: Schema.optionalKey(evidence),
  scoreBands: Schema.optionalKey(
    Schema.Array(
      Schema.Struct({
        key: Schema.String,
        label: Schema.String,
        shortLabel: Schema.optionalKey(Schema.String),
        min: Schema.Finite,
        max: Schema.Finite,
        tone: simpleResultToneSchema,
      }),
    ).pipe(Schema.mutable),
  ),
}) satisfies Schema.Decoder<LeanCalculatorCatalogEntry>;

export const leanCatalogSchema = Schema.Struct({
  engineVersion: Schema.String,
  count: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
  calculators: Schema.Array(calculator).pipe(Schema.mutable),
}) satisfies Schema.Decoder<LeanCatalogResponse>;

export const leanCalculatorSpecSchema = Schema.Union([
  Schema.Struct({ ok: Schema.Literal(true), calculator }),
  Schema.Struct({ ok: Schema.Literal(false), code: Schema.String }),
]);

export const leanEngineInfoSchema = Schema.Struct({
  engineVersion: Schema.String,
  calculatorsCount: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
}) satisfies Schema.Decoder<Omit<LeanEngineInfo, "engineRuntime">>;
