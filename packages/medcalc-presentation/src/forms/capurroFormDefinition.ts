import { Schema } from "effect";
import type { SimpleCalculatorField } from "../index";

const inputDefinition = Schema.Struct({
  description: Schema.String,
  required: Schema.Array(Schema.String),
  properties: Schema.Record(
    Schema.String,
    Schema.Struct({
      title: Schema.String,
      oneOf: Schema.Array(Schema.Struct({ const: Schema.String, title: Schema.String })).check(
        Schema.isMinLength(1),
      ),
    }),
  ),
});

export interface CapurroFormDefinition {
  fields: SimpleCalculatorField[];
  subtitle: string;
}

export function capurroFormFromSchema(
  inputSchema: unknown,
  expectedFields: readonly string[],
): CapurroFormDefinition {
  const { required, properties, description } =
    Schema.decodeUnknownSync(inputDefinition)(inputSchema);
  const fieldNames = new Set(required);
  if (
    required.length !== expectedFields.length ||
    !expectedFields.every((name) => fieldNames.has(name))
  ) {
    throw new Error("Campos inesperados no formulário de Capurro.");
  }
  const fields = required.map((name): SimpleCalculatorField => {
    const property = properties[name];
    if (!property) throw new Error(`O formulário de Capurro não define o campo ${name}.`);
    return {
      kind: "select",
      name,
      label: property.title,
      placeholder: "Selecione o achado observado",
      options: property.oneOf.map(({ const: value, title: label }) => ({ value, label })),
    };
  });
  return { fields, subtitle: description };
}
