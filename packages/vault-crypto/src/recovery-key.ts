import { randomBytes } from "node:crypto";
import { VaultCryptoError } from "./encoding";

const ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";
const LOOKUP = new Map<string, number>(ALPHABET.split("").map((char, index) => [char, index]));
const KEY_BYTES = 32;
const ENCODED_LENGTH = 52;

function encodeBase32(bytes: Uint8Array): string {
  let bits = 0;
  let value = 0;
  let output = "";
  for (const byte of bytes) {
    value = (value << 8) | byte;
    bits += 8;
    while (bits >= 5) {
      output += ALPHABET[(value >>> (bits - 5)) & 31]!;
      bits -= 5;
    }
  }
  if (bits > 0) output += ALPHABET[(value << (5 - bits)) & 31]!;
  return output;
}

function decodeBase32(encoded: string): Buffer {
  if (encoded.length !== ENCODED_LENGTH) throw new VaultCryptoError("format");
  let bits = 0;
  let value = 0;
  const output: number[] = [];
  for (const char of encoded) {
    const digit = LOOKUP.get(char);
    if (digit === undefined) throw new VaultCryptoError("format");
    value = (value << 5) | digit;
    bits += 5;
    if (bits >= 8) {
      output.push((value >>> (bits - 8)) & 255);
      bits -= 8;
    }
  }
  if (output.length !== KEY_BYTES || (value & ((1 << bits) - 1)) !== 0)
    throw new VaultCryptoError("format");
  return Buffer.from(output);
}

export function formatRecoveryKey(bytes: Uint8Array): string {
  if (!(bytes instanceof Uint8Array) || bytes.length !== KEY_BYTES)
    throw new VaultCryptoError("format");
  const encoded = encodeBase32(bytes);
  const groups: string[] = [];
  for (let offset = 0; offset < encoded.length; offset += 4)
    groups.push(encoded.slice(offset, offset + 4));
  return groups.join("-");
}

export function generateRecoveryKey(): string {
  const entropy = randomBytes(KEY_BYTES);
  try {
    return formatRecoveryKey(entropy);
  } finally {
    entropy.fill(0);
  }
}

export function normalizeRecoveryKey(raw: string): string {
  if (typeof raw !== "string" || !raw.isWellFormed()) throw new VaultCryptoError("format");
  const cleaned = raw
    .trim()
    .toUpperCase()
    .replaceAll(/[\s-]+/gu, "")
    .replaceAll("O", "0")
    .replaceAll(/[IL]/gu, "1");
  const decoded = decodeBase32(cleaned);
  try {
    return formatRecoveryKey(decoded);
  } finally {
    decoded.fill(0);
  }
}
