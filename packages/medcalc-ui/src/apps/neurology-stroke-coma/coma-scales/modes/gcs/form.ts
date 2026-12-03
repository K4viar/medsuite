import { Option, Schema } from "effect";
import { gcsInputSchema } from "@medsuite/medcalc-core/apps/neurology-stroke-coma/coma-scales/modes/gcs/schema";
import type { GcsInput } from "@medsuite/medcalc-core/apps/neurology-stroke-coma/coma-scales/modes/gcs/schema";

export type GcsFormInput = Partial<GcsInput>;

export const INITIAL_GCS_FORM_INPUT: GcsFormInput = {};

export function buildGcsInput(form: GcsFormInput): GcsInput | null {
  const parsed = Schema.decodeUnknownOption(gcsInputSchema)(form);
  return Option.isSome(parsed) ? parsed.value : null;
}
