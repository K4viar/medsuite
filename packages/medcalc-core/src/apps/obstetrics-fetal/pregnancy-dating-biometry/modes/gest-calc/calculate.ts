import { Option, Schema } from "effect";
import {
  evaluateLeanEnvelope,
  type ClinicalEvaluateOptions,
  type ClinicalEvaluation,
} from "../../../../../shared/clinical/index";
import { gestCalcResultSchema, type GestCalcInput, type GestCalcResult } from "./schema";

export type GestCalcEvaluation =
  | Extract<ClinicalEvaluation<GestCalcResult>, { ok: true }>
  | { ok: false; reason: string; field?: string };

export async function evaluateGestCalc(
  input: GestCalcInput,
  options?: ClinicalEvaluateOptions,
): Promise<GestCalcEvaluation> {
  const envelope = await evaluateLeanEnvelope("gest-calc", input, options);
  if (!envelope.ok) {
    const field = Object.keys(envelope.fieldErrors ?? {})[0];
    return { ok: false, reason: envelope.reason, ...(field && { field }) };
  }
  const result = Schema.decodeUnknownOption(gestCalcResultSchema)(envelope.value);
  if (!Option.isSome(result))
    throw new Error("O núcleo Lean retornou um resultado clínico incompatível.");
  return { ok: true, value: result.value };
}
