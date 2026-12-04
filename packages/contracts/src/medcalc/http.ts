import { Schema } from "effect";
import { ClinicalTrigger } from "./catalog";

export const MEDCALC_API_VERSION = "1.0.0";

const runtime = Schema.Literal("lean-native");
const api = { apiVersion: Schema.String };
const engine = { engineVersion: Schema.String, engineRuntime: runtime };
const strings = Schema.Array(Schema.String);
const verification = Schema.Struct({
  status: Schema.Literals(["compiled-only", "partially-verified", "domain-verified"]),
  provenProperties: strings,
  unverifiedScope: strings,
});
const object = Schema.Record(Schema.String, Schema.Unknown);
const clinicalTriggers = Schema.Array(
  ClinicalTrigger.pipe(
    Schema.fieldsAssign(
      Schema.Struct({ contexts: strings, vitals: strings, labs: strings }).fields,
    ),
  ),
);
const calculator = Schema.Struct({
  id: Schema.String,
  name: Schema.String,
  category: Schema.String,
  description: Schema.String,
  clinicalVersion: Schema.String,
  engineVersion: Schema.String,
  verification,
  references: strings,
  inputSchema: object,
  resultSchema: object,
  evidence: Schema.optional(object),
  scoreBands: Schema.optional(
    Schema.Array(
      Schema.Struct({
        key: Schema.String,
        label: Schema.String,
        shortLabel: Schema.optional(Schema.String),
        min: Schema.Finite,
        max: Schema.Finite,
        tone: Schema.String,
      }),
    ),
  ),
  priority: Schema.Boolean,
  clinicalTriggers,
});

export const MedCalcHealth = Schema.Struct({
  ...api,
  ...engine,
  status: Schema.Literal("ok"),
  calculatorsCount: Schema.Int,
});
export type MedCalcHealth = typeof MedCalcHealth.Type;
export const MedCalcCatalog = Schema.Struct({
  ...api,
  ...engine,
  count: Schema.Int,
  calculators: Schema.Array(calculator),
});
export type MedCalcCatalog = typeof MedCalcCatalog.Type;
export const MedCalcCalculator = Schema.Struct({
  ...api,
  ok: Schema.Literal(true),
  engineRuntime: runtime,
  calculator,
});
export type MedCalcCalculator = typeof MedCalcCalculator.Type;
export const MedCalcPriorityCatalog = Schema.Struct({
  ...api,
  calculators: Schema.Array(Schema.Struct({ id: Schema.String, clinicalTriggers })),
});
export type MedCalcPriorityCatalog = typeof MedCalcPriorityCatalog.Type;

const evaluation = {
  ...engine,
  calculatorId: Schema.String,
  clinicalVersion: Schema.String,
};
const success = {
  ...evaluation,
  ok: Schema.Literal(true),
  verification,
  value: object,
};
const failure = {
  ok: Schema.Literal(false),
  calculatorId: Schema.String,
  code: Schema.String,
  reason: Schema.String,
  clinicalVersion: Schema.optional(Schema.String),
  engineVersion: Schema.optional(Schema.String),
  engineRuntime: Schema.optional(runtime),
  fieldErrors: Schema.optional(Schema.Record(Schema.String, Schema.String)),
};
export const MedCalcEvaluation = Schema.Struct({ ...api, ...success });
export type MedCalcEvaluation = typeof MedCalcEvaluation.Type;

export interface MedCalcBatchRequest {
  readonly id?: string;
  readonly calculatorId: string;
  readonly input: Readonly<Record<string, unknown>>;
}
const batchItem = { index: Schema.Int, id: Schema.optional(Schema.String), status: Schema.Int };
export const MedCalcBatchEvaluation = Schema.Struct({
  ...api,
  ok: Schema.Literal(true),
  engineRuntime: runtime,
  count: Schema.Int,
  results: Schema.Array(
    Schema.Union([
      Schema.Struct({ ...batchItem, ...success }),
      Schema.Struct({ ...batchItem, ...failure, apiVersion: Schema.optional(Schema.String) }),
    ]),
  ),
});
export type MedCalcBatchEvaluation = typeof MedCalcBatchEvaluation.Type;
