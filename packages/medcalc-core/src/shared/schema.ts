import { Effect, Schema, SchemaAST, SchemaIssue, SchemaParser, SchemaTransformation } from "effect";

export function strictStruct<
  const Fields extends Readonly<Record<PropertyKey, Schema.ConstraintCodec<unknown, unknown>>>,
>(schema: Schema.Struct<Fields>) {
  const keys = new Set(Object.keys(schema.fields));
  const parse =
    <A>(
      parser: (
        input: unknown,
        options: SchemaAST.ParseOptions,
      ) => Effect.Effect<A, SchemaIssue.Issue>,
    ) =>
    (input: unknown, _ast: SchemaAST.AST, options: SchemaAST.ParseOptions) => {
      if (typeof input === "object" && input !== null && !Array.isArray(input)) {
        const unknown: string[] = [];
        for (const key in input) {
          if (!keys.has(key)) unknown.push(key);
        }
        if (unknown.length > 0) {
          return Effect.fail(
            new SchemaIssue.InvalidValue(
              {
                message: `Unrecognized key${unknown.length === 1 ? "" : "s"}: ${unknown.map((key) => JSON.stringify(key)).join(", ")}`,
              },
              input,
              options,
            ),
          );
        }
      }
      return parser(input, options);
    };
  return Schema.make<Schema.Codec<typeof schema.Type, typeof schema.Encoded>>(
    new SchemaAST.Declaration(
      [schema.ast],
      () => parse(SchemaParser.decodeUnknownEffect(schema)),
      {
        additionalProperties: false,
        toCodec: () => new SchemaAST.Link(schema.ast, SchemaTransformation.passthrough()),
      },
      undefined,
      undefined,
      undefined,
      undefined,
      () => parse(SchemaParser.encodeUnknownEffect(schema)),
    ),
  );
}
