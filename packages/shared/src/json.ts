export function stableJsonStringify(value: unknown): string {
  const result = JSON.stringify(value, (_key, item: unknown) => {
    if (item !== null && typeof item === "object" && !Array.isArray(item))
      return Object.fromEntries(
        Object.keys(item)
          .toSorted()
          .map((key) => [key, Reflect.get(item, key)]),
      );
    return item;
  });
  if (result === undefined) throw new Error("Valor não serializável como JSON.");
  return result;
}
