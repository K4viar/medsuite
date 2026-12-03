import { withFieldDefault } from "./schema";
import { Struct, Schema } from "effect";
import { CoercedNumber } from "./primitives/validators";

export const idSchema = Schema.String.check(
  Schema.isPattern(
    /^(?:[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}|00000000-0000-0000-0000-000000000000|ffffffff-ffff-ffff-ffff-ffffffffffff)$/u,
  ),
);

function isCalendarDate(date: string) {
  const utc = new Date(date);
  return Number.isFinite(utc.getTime()) && utc.toISOString().slice(0, 10) === date;
}

export const isoDateTimeSchema = Schema.String.check(
  Schema.isPattern(
    /^\d{4}-\d{2}-\d{2}T(?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d(?:\.\d+)?(?:Z|[+-](?:[01]\d|2[0-3]):[0-5]\d)$/u,
  ),
  Schema.makeFilter((value) => isCalendarDate(value.slice(0, 10)), {
    toJsonSchema: () => ({ format: "date-time" }),
  }),
);

export const localDateSchema = Schema.String.check(Schema.isPattern(/^\d{4}-\d{2}-\d{2}$/u));

export const calendarDateSchema = localDateSchema.check(
  Schema.makeFilter(isCalendarDate, {
    message: "Informe uma data válida.",
    toJsonSchema: () => ({ format: "date" }),
  }),
);

export type JsonValue =
  string | number | boolean | null | JsonValue[] | { [key: string]: JsonValue };

const JsonValueSchema: Schema.Codec<JsonValue> = Schema.suspend(() =>
  Schema.Union([
    Schema.String,
    Schema.Finite,
    Schema.Boolean,
    Schema.Null,
    Schema.Array(JsonValueSchema).pipe(Schema.mutable),
    Schema.Record(Schema.String, JsonValueSchema),
  ]),
).annotate({ identifier: "JsonValue" });

export const jsonValueSchema = JsonValueSchema;

export const paginationQuerySchema = Schema.Struct({
  limit: withFieldDefault(
    CoercedNumber.check(Schema.isInt(), Schema.isBetween({ minimum: 1, maximum: 100 })),
    () => 50,
  ),
  offset: withFieldDefault(
    CoercedNumber.check(Schema.isInt(), Schema.isGreaterThanOrEqualTo(0)),
    () => 0,
  ),
}).mapFields(Struct.map(Schema.mutableKey));
