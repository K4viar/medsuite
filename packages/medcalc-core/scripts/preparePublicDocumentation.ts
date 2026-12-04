import { Schema } from "effect";
import { createHash } from "node:crypto";

import { publicCalculatorMetadata } from "../src/registry";
import { calculatorCategorySchema, type CalculatorCategory } from "../src/registry/contracts";
import { documentationKey, evidenceCalculatorId } from "../src/registry/documentation";
import {
  publicInstrumentDocSchema,
  type PreparedDocumentationMap,
  type PublicInstrumentDoc,
} from "../src/registry/documentationTypes";

const documentedCalculatorsSchema = Schema.Array(
  Schema.Struct({
    id: Schema.String,
    category: calculatorCategorySchema,
    clinicalVersion: Schema.String,
    evidence: Schema.Struct({ publicDocs: Schema.Array(publicInstrumentDocSchema) }),
  }),
);

export function preparePublicDocumentation(evidenceReport: unknown) {
  const calculators = Schema.decodeUnknownSync(documentedCalculatorsSchema)(evidenceReport);
  const byId = new Map(calculators.map((calculator) => [calculator.id, calculator]));
  const ids = [...byId.keys()];
  const categories = new Map<CalculatorCategory, PreparedDocumentationMap>();
  const published = new Set<PublicInstrumentDoc>();
  for (const meta of publicCalculatorMetadata) {
    const entries = categories.get(meta.category) ?? {};
    categories.set(meta.category, entries);
    for (const tool of meta.tools?.length ? meta.tools : [undefined]) {
      const key = documentationKey(meta, tool);
      const id = evidenceCalculatorId(ids, meta, tool);
      const calculator = id === undefined ? undefined : byId.get(id);
      if (!calculator || calculator.category !== meta.category) {
        throw new Error(`Public documentation has no Lean descriptor in ${meta.category}: ${key}`);
      }
      const doc = calculator.evidence.publicDocs.find((view) => view.toolId === tool?.id);
      if (!doc || published.has(doc)) {
        throw new Error(`Expected one Lean public document for ${key} on ${calculator.id}`);
      }
      const { clinicalVersion } = calculator;
      const version = tool?.version ?? meta.version;
      if (clinicalVersion !== version) {
        throw new Error(
          `Public documentation version mismatch for ${key}: Lean ${clinicalVersion}, registry ${version}`,
        );
      }
      const { toolId: _toolId, claimIds: _claimIds, ...content } = doc;
      entries[key] = { ...content, implementationVersion: clinicalVersion };
      published.add(doc);
    }
  }
  for (const { id, evidence } of calculators) {
    for (const doc of evidence.publicDocs) {
      if (!published.has(doc))
        throw new Error(
          `Lean public document has no public destination: ${id}/${doc.toolId ?? ""}`,
        );
    }
  }

  const files = calculatorCategorySchema.literals.map((category) => {
    const json = JSON.stringify(categories.get(category) ?? {});
    const digest = createHash("sha256").update(json).digest("hex").slice(0, 20);
    return { category, file: `docs/${category}-${digest}.json`, json };
  });
  const documentationByCategory = Object.fromEntries(
    files.map(({ category, file }) => [category, file]),
  );
  return { documentationByCategory, files };
}
