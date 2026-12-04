import { Schema } from "effect";
import {
  getLeanCalculatorSpec,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { metadata } from "./metadata";

const ageGroupSchema = Schema.Struct({
  title: Schema.Literals(["infant", "child"]),
  minimum: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
  maximum: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
});

const definitionSchema = Schema.Struct({
  description: Schema.String,
  properties: Schema.Struct({
    ageMonths: Schema.Struct({
      oneOf: Schema.Array(ageGroupSchema).check(Schema.isMinLength(2), Schema.isMaxLength(2)),
    }),
  }),
});

export type PediatricGcsAgeGroups = readonly (typeof ageGroupSchema.Type)[];

export async function loadPediatricGcsConfiguration(options?: ClinicalEvaluateOptions) {
  const descriptor = await getLeanCalculatorSpec(metadata.id, options);
  const definition = Schema.decodeUnknownSync(definitionSchema)(descriptor?.inputSchema);
  return {
    ageGroups: definition.properties.ageMonths.oneOf,
    classificationNote: definition.description,
  };
}

export function getPediatricGcsDescriptorSet(
  ageMonths: number | null,
  groups: PediatricGcsAgeGroups,
) {
  if (ageMonths === null) return null;
  return (
    groups.find(({ minimum, maximum }) => minimum <= ageMonths && ageMonths <= maximum)?.title ??
    null
  );
}
