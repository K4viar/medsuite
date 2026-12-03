import { Schema } from "effect";
import { NonEmptyString } from "../schema";
import { jsonValueSchema } from "../shared";

export const PiiCategory = Schema.Literals([
  "name",
  "document_id",
  "birth_date",
  "phone",
  "email",
  "address",
  "record_id",
  "other",
]);
export type PiiCategory = Schema.Schema.Type<typeof PiiCategory>;

export const DeidentificationToken = Schema.Struct({
  token: NonEmptyString,
  category: PiiCategory,
  originalValue: NonEmptyString,
});
export type DeidentificationToken = Schema.Schema.Type<typeof DeidentificationToken>;

export const DeidentificationMap = Schema.Array(DeidentificationToken);
export type DeidentificationMap = Schema.Schema.Type<typeof DeidentificationMap>;

export const DeidentifiedPayload = Schema.Struct({
  content: jsonValueSchema,
});
export type DeidentifiedPayload = Schema.Schema.Type<typeof DeidentifiedPayload>;
