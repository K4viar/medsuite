import { Schema } from "effect";
import { parseSchemaForm, type SchemaFormOptions } from "./schemaForm";
import type { SimpleCalculatorField } from "./fields";
import type { SimpleFormState } from "./simpleForm";

type SelectField = Extract<SimpleCalculatorField, { kind: "select" }>;
export type LeanQuestionnaireField = SelectField & { numeric: boolean };

const inputSchema = Schema.Struct({
  properties: Schema.Record(
    Schema.String,
    Schema.Struct({
      type: Schema.Literals(["integer", "string"]),
      title: Schema.String,
      description: Schema.optional(Schema.String),
      oneOf: Schema.Array(
        Schema.Struct({
          const: Schema.Union([Schema.Finite.check(Schema.isInt()), Schema.String]),
          title: Schema.String,
        }),
      ).check(Schema.isMinLength(1)),
    }),
  ),
});

export function questionnaireFieldsFromSchema(schema: unknown): LeanQuestionnaireField[] {
  const { properties } = Schema.decodeUnknownSync(inputSchema)(schema);
  return Object.entries(properties).map(([name, property]) => ({
    kind: "select",
    name,
    label: property.title,
    ...(property.description && { helper: property.description }),
    numeric: property.type === "integer",
    options: property.oneOf.map(({ const: value, title }) => ({
      value: String(value),
      label: title,
    })),
  }));
}

export function parseLeanQuestionnaire<TInput>(
  form: SimpleFormState,
  fields: readonly LeanQuestionnaireField[],
  schema: Schema.Decoder<TInput>,
  options?: Pick<SchemaFormOptions, "optionalFields">,
) {
  return parseSchemaForm(form, fields, schema, {
    ...options,
    numericSelects: fields.filter((field) => field.numeric).map((field) => field.name),
  });
}

export function questionnaireParser<TInput>(
  schema: Schema.Decoder<TInput>,
  optionalFields: readonly string[] = [],
) {
  return (form: SimpleFormState, fields: readonly LeanQuestionnaireField[]) =>
    parseLeanQuestionnaire(form, fields, schema, { optionalFields });
}
