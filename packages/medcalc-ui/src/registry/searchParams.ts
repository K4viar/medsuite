import { Effect, Option, Schema } from "effect";
import { calculatorCategorySchema } from "./contracts";
import { calculatorIntents } from "./navigation";
import { CATALOG_BY_KEY } from "./catalog";

function optionalSearchField<S extends Schema.Top>(schema: S) {
  const optional = Schema.optional(schema);
  return optional.pipe(
    Schema.catchDecoding<typeof optional>(() => Effect.succeed(Option.some(undefined))),
  );
}

const hubSearchSchema = Schema.Struct({
  q: optionalSearchField(Schema.String.check(Schema.isMaxCodePoints(200))),
  category: optionalSearchField(calculatorCategorySchema),
  intent: optionalSearchField(Schema.Literals(calculatorIntents)),
  view: optionalSearchField(Schema.Literals(["all", "favorites", "recent"])),
});
export type HubSearch = typeof hubSearchSchema.Type;
export const parseHubSearch = Schema.decodeUnknownSync(hubSearchSchema);

const calculatorSearchSchema = Schema.Struct({
  tool: Schema.optional(
    Schema.String.check(Schema.isMinCodePoints(1), Schema.isMaxCodePoints(100)),
  ),
});

const decodeCalculatorSearch = Schema.decodeUnknownOption(calculatorSearchSchema);
export function parseCalculatorSearch(input: unknown): typeof calculatorSearchSchema.Type {
  return Option.getOrElse(decodeCalculatorSearch(input), () => ({}));
}

export interface HubReturn {
  search: HubSearch;
  entryKey: string;
  origin?: "frequent" | undefined;
}

const hubReturnSchema = Schema.Struct({
  search: hubSearchSchema,
  entryKey: Schema.String.check(Schema.makeFilter((key) => CATALOG_BY_KEY.has(key))),
  origin: Schema.optional(Schema.Literal("frequent")),
});
const decodeHubReturn = Schema.decodeUnknownOption(hubReturnSchema);
export function parseHubReturn(value: unknown): HubReturn | undefined {
  return Option.getOrUndefined(decodeHubReturn(value));
}

declare module "@tanstack/history" {
  interface HistoryState {
    hubReturn?: HubReturn | undefined;
  }
}
