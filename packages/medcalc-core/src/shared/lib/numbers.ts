export function parseFiniteNumber(raw: string): number | null {
  const normalized = raw.trim().replace(",", ".");
  if (!/^[+-]?(?:\d+(?:\.\d+)?|\.\d+)(?:[eE][+-]?\d+)?$/.test(normalized)) return null;

  const value = Number(normalized);
  return Number.isFinite(value) ? value : null;
}

export function parsePositiveNumber(raw: string): number | null {
  const value = parseFiniteNumber(raw);
  return value !== null && value > 0 ? value : null;
}

export function isAmbiguousThousandsGrouping(raw: string): boolean {
  return /^[+-]?[1-9]\d{0,2}(?:\.\d{3})+$/.test(raw.trim());
}
