export function keyedJsonItems<T>(items: readonly T[]) {
  const occurrences = new Map<string, number>();
  return items.map((item) => {
    const identity = JSON.stringify(item);
    const occurrence = occurrences.get(identity) ?? 0;
    occurrences.set(identity, occurrence + 1);
    return { item, key: JSON.stringify([identity, occurrence]) };
  });
}
