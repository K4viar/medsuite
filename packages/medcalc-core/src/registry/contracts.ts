import { Schema } from "effect";
export const calculatorCategorySchema = Schema.Literals([
  "cardiovascular",
  "thrombosis-bleeding",
  "critical-care-sepsis",
  "respiratory-oxygenation",
  "renal-electrolytes-acid-base",
  "gastro-hepatology",
  "emergency-trauma",
  "neurology-stroke-coma",
  "obstetrics-fetal",
  "neonatal-pediatrics",
  "pharmacology-dosing-conversions",
  "oncology-hematology",
  "rheumatology-dermatology",
  "endocrine-metabolic-nutrition",
  "perioperative-anesthesia",
  "functional-palliative",
  "habits-screening-prevention",
]);

export type CalculatorCategory = typeof calculatorCategorySchema.Type;

export const calculatorToolSchema = Schema.Struct({
  id: Schema.String.check(Schema.isMinCodePoints(1)).check(Schema.isMaxCodePoints(100)),
  name: Schema.String.check(Schema.isMinCodePoints(1)).check(Schema.isMaxCodePoints(200)),
  description: Schema.String.check(Schema.isMinCodePoints(1)).check(Schema.isMaxCodePoints(500)),
  tags: Schema.Array(Schema.String).pipe(Schema.mutable),
  mode: Schema.optional(Schema.String),
  selection: Schema.optional(Schema.String),
  references: Schema.optional(Schema.Array(Schema.String).pipe(Schema.mutable)),
  version: Schema.optional(Schema.String.check(Schema.isPattern(/^\d+\.\d+\.\d+$/))),
}).check(
  Schema.makeFilter((tool) =>
    tool.mode || tool.selection ? undefined : "An instrument requires a destination",
  ),
);

export type CalculatorTool = typeof calculatorToolSchema.Type;

export const calculatorMetadataSchema = Schema.Struct({
  id: Schema.String.check(Schema.isMinCodePoints(1)).check(Schema.isMaxCodePoints(100)),
  name: Schema.String.check(Schema.isMinCodePoints(1)).check(Schema.isMaxCodePoints(200)),
  category: calculatorCategorySchema,
  description: Schema.String.check(Schema.isMinCodePoints(1)).check(Schema.isMaxCodePoints(500)),
  version: Schema.String.check(Schema.isPattern(/^\d+\.\d+\.\d+$/)),
  references: Schema.Array(Schema.String).pipe(Schema.mutable),
  tags: Schema.Array(Schema.String).pipe(Schema.mutable),
  tools: Schema.optional(
    Schema.Array(calculatorToolSchema)
      .pipe(Schema.mutable)
      .check(
        Schema.makeFilter((tools) =>
          new Set(tools.map((tool) => tool.id)).size === tools.length
            ? undefined
            : "Duplicate instrument id",
        ),
      ),
  ),
});

export type CalculatorMetadata = typeof calculatorMetadataSchema.Type;

export interface CalculatorAppProps {
  meta: CalculatorMetadata;
  tool?: CalculatorTool | undefined;
  onToolChange?: ((toolId: string) => void | boolean | Promise<void | boolean>) | undefined;
}
