import type { Database } from "bun:sqlite";
import { VaultError } from "./format";

export const proofPageBytes = 4096;
const slotBytes = 3072;
const lengthBytes = 2;
const twoByteVarint = (value: number) => [0x80 | (value >>> 7), value & 0x7f];
const blobSerialType = twoByteVarint(12 + 2 * slotBytes);
const recordHeader = [1 + blobSerialType.length, ...blobSerialType];
const singletonRowId = 1;
const cellPrefix = Buffer.from([
  ...twoByteVarint(slotBytes + recordHeader.length),
  singletonRowId,
  ...recordHeader,
]);

export function createImageProof(sqlite: Database): void {
  sqlite.exec(
    `CREATE TABLE vault_verification(proof BLOB NOT NULL CHECK(length(proof)=${slotBytes})) STRICT; INSERT INTO vault_verification(rowid, proof) VALUES(1, zeroblob(${slotBytes}))`,
  );
}

function storedSlot(sqlite: Database): Buffer {
  const rows = sqlite
    .query<{ rowid: number; proof: Uint8Array | null }, []>(
      `SELECT rowid, CASE WHEN typeof(proof)='blob' AND length(proof)=${slotBytes} THEN proof END AS proof FROM main.vault_verification LIMIT 2`,
    )
    .all();
  if (rows.length !== 1 || rows[0]?.rowid !== 1 || rows[0].proof?.byteLength !== slotBytes)
    throw new VaultError("integrity");
  return Buffer.from(rows[0].proof);
}

export function readImageProof(sqlite: Database): Buffer | null {
  const slot = storedSlot(sqlite);
  const length = slot.readUInt16BE();
  const end = lengthBytes + length;
  if (end > slotBytes || slot.subarray(end).some((byte) => byte !== 0))
    throw new VaultError("integrity");
  return length === 0 ? null : slot.subarray(lengthBytes, end);
}

export function writeImageProof(sqlite: Database, bytes: Uint8Array): void {
  if (!sqlite.inTransaction || !bytes.byteLength || bytes.byteLength > slotBytes - lengthBytes)
    throw new VaultError("integrity");
  const slot = Buffer.alloc(slotBytes);
  slot.writeUInt16BE(bytes.byteLength);
  slot.set(bytes, lengthBytes);
  const result = sqlite.query("UPDATE main.vault_verification SET proof=? WHERE rowid=1").run(slot);
  if (result.changes !== 1) throw new VaultError("integrity");
}

export function imageProofPage(sqlite: Database) {
  const page = sqlite
    .query<{ rootpage: number }, []>(
      "SELECT rootpage FROM main.sqlite_schema WHERE type='table' AND name='vault_verification'",
    )
    .get()?.rootpage;
  if (!page || !Number.isSafeInteger(page) || page <= 1) throw new VaultError("integrity");
  return { page, slot: storedSlot(sqlite) };
}

export function maskImageProofPage(page: Buffer, slot: Buffer): boolean {
  const valueOffset = proofPageBytes - slotBytes;
  const cellOffset = valueOffset - cellPrefix.length;
  if (
    page.length !== proofPageBytes ||
    page[0] !== 13 ||
    page.readUInt16BE(3) !== 1 ||
    page.readUInt16BE(8) !== cellOffset ||
    !page.subarray(cellOffset, valueOffset).equals(cellPrefix) ||
    !page.subarray(valueOffset).equals(slot)
  )
    return false;
  page.fill(0, valueOffset);
  return true;
}
