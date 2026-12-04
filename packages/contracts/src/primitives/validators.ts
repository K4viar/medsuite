import { Effect, Schema, SchemaGetter, SchemaIssue } from "effect";

export const EmailString = Schema.String.check(
  Schema.isPattern(
    /^(?:[A-Za-z0-9_'+-]+\.)*[A-Za-z0-9_'+-]*[A-Za-z0-9_+-]@(?:[A-Za-z0-9][A-Za-z0-9-]*\.)+[A-Za-z]{2,}$/u,
  ),
);

export const CoercedNumber = Schema.Unknown.pipe(
  Schema.decodeTo(Schema.Finite, {
    decode: SchemaGetter.transformEffect((value, options) => {
      try {
        return Effect.succeed(Number(value));
      } catch {
        return Effect.fail(
          new SchemaIssue.InvalidValue({ message: "Valor numérico inválido" }, value, options),
        );
      }
    }),
    encode: SchemaGetter.passthrough(),
  }),
);
