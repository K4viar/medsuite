import { Option, Schema } from "effect";
import type { SimpleCalculatorField } from "./fields";

const catalogProperties = Schema.Struct({
  properties: Schema.Record(Schema.String, Schema.Unknown),
});
const optionsSchema = Schema.Struct({
  oneOf: Schema.optional(
    Schema.Array(
      Schema.Struct({ const: Schema.Union([Schema.String, Schema.Finite]), title: Schema.String }),
    ),
  ),
  description: Schema.optional(Schema.String),
  "x-medcalc-display": Schema.optional(Schema.Struct({ helper: Schema.optional(Schema.String) })),
});

function schemaForField(schema: unknown, name: string): unknown {
  for (const part of name.split(".")) {
    const descriptor = Schema.decodeUnknownOption(catalogProperties)(schema);
    if (!Option.isSome(descriptor)) return undefined;
    schema = descriptor.value.properties[part];
  }
  return schema;
}

export function applyLeanFormOptions(
  fields: SimpleCalculatorField[],
  schema: unknown,
): SimpleCalculatorField[] {
  if (!schema) return fields;

  return fields.map((field) => {
    const options = Schema.decodeUnknownOption(optionsSchema)(schemaForField(schema, field.name));
    if (!Option.isSome(options)) return field;
    const helper = options.value["x-medcalc-display"]?.helper;
    if (field.kind !== "select" || !options.value.oneOf)
      return helper ? { ...field, helper } : field;
    const labels = new Map(
      options.value.oneOf.map((option) => [String(option.const), option.title]),
    );
    const selectHelper = helper ?? options.value.description;
    return {
      ...field,
      ...(selectHelper ? { helper: selectHelper } : {}),
      options: field.options.map((option) => ({
        ...option,
        label: labels.get(option.value) ?? option.label,
      })),
    };
  });
}
