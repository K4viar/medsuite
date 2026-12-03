import canonicalize from "canonicalize";

export class VaultCryptoError extends Error {
  constructor(readonly code: "format" | "authentication" | "parameters") {
    super("Vault cryptographic operation refused");
    this.name = "VaultCryptoError";
  }
}

export function canonicalBytes(value: unknown, maxBytes = 2097152): Buffer<ArrayBuffer> {
  const pending = [{ value, depth: 0 }];
  let nodes = 0;
  let characters = 0;
  while (pending.length) {
    const entry = pending.pop()!;
    if (++nodes > 100000 || entry.depth > 64) throw new VaultCryptoError("format");
    const item = entry.value;
    if (typeof item === "string") characters += item.length;
    else if (typeof item === "number") {
      if (!Number.isFinite(item)) throw new VaultCryptoError("format");
    } else if (item !== null && typeof item !== "boolean") {
      if (typeof item !== "object") throw new VaultCryptoError("format");
      const array = Array.isArray(item);
      if (
        !array &&
        Object.getPrototypeOf(item) !== Object.prototype &&
        Object.getPrototypeOf(item) !== null
      )
        throw new VaultCryptoError("format");
      const keys = Object.keys(item);
      if (Object.getOwnPropertyNames(item).length !== keys.length + (array ? 1 : 0))
        throw new VaultCryptoError("format");
      if (Object.getOwnPropertySymbols(item).length || (array && keys.length !== item.length))
        throw new VaultCryptoError("format");
      for (const name of keys) {
        const descriptor = Object.getOwnPropertyDescriptor(item, name)!;
        if (!("value" in descriptor)) throw new VaultCryptoError("format");
        if (array && (!/^(0|[1-9][0-9]*)$/u.test(name) || Number(name) >= item.length))
          throw new VaultCryptoError("format");
        characters += name.length;
        pending.push({ value: descriptor.value, depth: entry.depth + 1 });
      }
    }
    if (characters > maxBytes) throw new VaultCryptoError("format");
  }
  try {
    const serialized = canonicalize(value);
    if (serialized === undefined) throw new VaultCryptoError("format");
    const bytes = Buffer.from(serialized, "utf8");
    if (bytes.length > maxBytes) throw new VaultCryptoError("format");
    return bytes;
  } catch {
    throw new VaultCryptoError("format");
  }
}

export function exactObject(value: unknown, fields: readonly string[]): Record<string, unknown> {
  if (!value || typeof value !== "object" || Array.isArray(value))
    throw new VaultCryptoError("format");
  if (Object.getPrototypeOf(value) !== Object.prototype && Object.getPrototypeOf(value) !== null)
    throw new VaultCryptoError("format");
  const descriptors = Object.getOwnPropertyDescriptors(value);
  if (Reflect.ownKeys(value).length !== fields.length) throw new VaultCryptoError("format");
  const entries: Array<[string, unknown]> = [];
  for (const field of fields) {
    const descriptor = descriptors[field];
    if (!descriptor?.enumerable || !("value" in descriptor)) throw new VaultCryptoError("format");
    entries.push([field, descriptor.value]);
  }
  return Object.fromEntries(entries);
}

export function decodeBytes(value: unknown, maximum: number, exact?: number): Buffer {
  if (
    typeof value !== "string" ||
    value.length > Math.ceil((maximum * 4) / 3) ||
    !/^[A-Za-z0-9_-]*$/u.test(value)
  )
    throw new VaultCryptoError("format");
  const bytes = Buffer.from(value, "base64url");
  if (
    bytes.length > maximum ||
    (exact !== undefined && bytes.length !== exact) ||
    bytes.toString("base64url") !== value
  )
    throw new VaultCryptoError("format");
  return bytes;
}

export function positiveVersion(value: unknown): number {
  if (typeof value !== "number" || !Number.isSafeInteger(value) || value < 1 || value > 2147483647)
    throw new VaultCryptoError("format");
  return value;
}

export function identifier(value: unknown): string {
  if (typeof value !== "string" || !/^[A-Za-z0-9_-]{1,128}$/u.test(value))
    throw new VaultCryptoError("format");
  return value;
}

export function requireKey(key: Uint8Array): void {
  if (!(key instanceof Uint8Array) || key.length !== 32) throw new VaultCryptoError("format");
}
