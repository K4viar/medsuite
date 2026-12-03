import { Effect, Schema, SchemaGetter } from "effect";

export const DateTimeString = Schema.String.check(
  Schema.isPattern(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:\d{2})$/u),
).pipe(Schema.brand("DateTimeString"));
export const LocalDateString = Schema.String.check(Schema.isPattern(/^\d{4}-\d{2}-\d{2}$/u)).pipe(
  Schema.brand("LocalDateString"),
);
const uuidShape = /^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/u;
export const UuidString = Schema.String.check(
  Schema.isPattern(uuidShape, {
    toJsonSchema: () => ({ format: "uuid", pattern: uuidShape.source }),
  }),
);
export const NonEmptyString = Schema.String.check(Schema.isMinLength(1));

export const UrlString = Schema.String.check(
  Schema.makeFilter((value) => {
    try {
      return new URL(value).href.length > 0;
    } catch {
      return false;
    }
  }),
);
export const ActorIdString = Schema.String.check(
  Schema.isMinLength(1),
  Schema.isMaxLength(128),
  Schema.makeFilter((value) => value.trim() === value),
);

export function withFieldDefault<S extends Schema.Constraint>(
  schema: S,
  defaultValue: () => NoInfer<S["Type"]>,
) {
  return Schema.optional(schema).pipe(
    Schema.decodeTo(Schema.toType(schema), {
      decode: SchemaGetter.withDefault(Effect.sync(defaultValue)),
      encode: SchemaGetter.required(),
    }),
  );
}

export function hasUpdateFields(fields: Schema.Struct.Fields, value: object, revisionKey?: string) {
  return Object.entries(value).some(
    ([key, entry]) => key !== revisionKey && entry !== undefined && Object.hasOwn(fields, key),
  );
}
