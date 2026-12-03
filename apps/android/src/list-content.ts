export function keyedContent<T>(values: readonly T[]) {
  const occurrences = new Map<string, number>();
  return values.map((value) => {
    const content = JSON.stringify(value) ?? "undefined";
    const occurrence = occurrences.get(content) ?? 0;
    occurrences.set(content, occurrence + 1);
    return { key: `${occurrence}:${content}`, value };
  });
}
