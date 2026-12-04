import { Schema } from "effect";
import { calculatorCategorySchema } from "./contracts";

const documentationTopicSchema = Schema.Literals([
  "method",
  "population",
  "inputs",
  "calculation",
  "thresholds",
  "interpretation",
  "limitations",
  "variant",
]);

export type DocumentationTopic = typeof documentationTopicSchema.Type;

export const documentationTopicLabels: Record<DocumentationTopic, string> = {
  method: "Método",
  population: "População",
  inputs: "Entradas e unidades",
  calculation: "Cálculo ou escore implementado",
  thresholds: "Limiares e faixas",
  interpretation: "Interpretação",
  limitations: "Limitações",
  variant: "Versão ou modificação utilizada",
};

const checkedClinicalSourceSchema = Schema.Struct({
  id: Schema.String,
  citation: Schema.String,
  href: Schema.optionalKey(Schema.String),
  role: Schema.Literals(["definition", "context", "limitation"]),
  supports: Schema.Array(documentationTopicSchema).check(Schema.isMinLength(1)),
  technicalCheck: Schema.Struct({
    status: Schema.Literals([
      "relevant-content-checked",
      "abstract-checked",
      "metadata-checked",
      "unavailable",
    ]),
    checkedOn: Schema.String,
    note: Schema.String.check(Schema.isMinCodePoints(1)),
  }),
});

const publicDocContentSchema = Schema.Struct({
  method: Schema.String,
  population: Schema.String,
  variant: Schema.String,
  inputs: Schema.Array(
    Schema.Struct({
      label: Schema.String,
      unit: Schema.String,
      notes: Schema.optionalKey(Schema.String),
    }),
  ),
  calculation: Schema.String,
  thresholds: Schema.String,
  interpretation: Schema.String,
  limitations: Schema.String,
  sources: Schema.Array(checkedClinicalSourceSchema),
  correspondence: Schema.Struct({
    status: Schema.Literals(["matched", "partial", "divergence", "not-confirmed"]),
    summary: Schema.String,
  }),
  discrepancies: Schema.Array(
    Schema.Struct({
      claim: Schema.String,
      observed: Schema.String,
      sources: Schema.Array(Schema.String),
      nature: Schema.String,
      humanDecision: Schema.String,
    }),
  ),
});

export const publicInstrumentDocSchema = publicDocContentSchema.pipe(
  Schema.fieldsAssign({
    toolId: Schema.optionalKey(Schema.String),
    claimIds: Schema.optionalKey(Schema.Array(Schema.String)),
  }),
);

const preparedInstrumentDocumentationSchema = publicDocContentSchema.pipe(
  Schema.fieldsAssign({
    implementationVersion: Schema.String,
  }),
);

export const preparedDocumentationMapSchema = Schema.Record(
  Schema.String,
  preparedInstrumentDocumentationSchema,
);

export const publishedDocumentationConfigSchema = Schema.Struct({
  evidenceDocument: Schema.String.check(Schema.isPattern(/^evidence-[a-f0-9]{20}\.html$/)),
  evidenceCalculatorIds: Schema.Array(Schema.String),
  documentationByCategory: Schema.Record(
    calculatorCategorySchema,
    Schema.String.check(Schema.isPattern(/^docs\/[a-z0-9-]+-[a-f0-9]{20}\.json$/)),
  ),
});

export type CheckedClinicalSource = typeof checkedClinicalSourceSchema.Type;
export type PublicInstrumentDoc = typeof publicInstrumentDocSchema.Type;
export type PreparedInstrumentDocumentation = typeof preparedInstrumentDocumentationSchema.Type;
export type PreparedDocumentationMap = typeof preparedDocumentationMapSchema.Type;
export type PublishedDocumentationConfig = typeof publishedDocumentationConfigSchema.Type;

export const sourceCheckLabels: Record<CheckedClinicalSource["technicalCheck"]["status"], string> =
  {
    "relevant-content-checked": "Trechos pertinentes conferidos",
    "abstract-checked": "Resumo conferido; conteúdo integral não confirmado",
    "metadata-checked": "Referência localizada; conteúdo não confirmado",
    unavailable: "Conteúdo não acessível nesta conferência",
  };

export const correspondenceLabels: Record<
  PreparedInstrumentDocumentation["correspondence"]["status"],
  string
> = {
  matched: "Correspondência técnica conferida no escopo descrito",
  partial: "Correspondência técnica parcial",
  divergence: "Divergência registrada",
  "not-confirmed": "Correspondência ainda não confirmada",
};
