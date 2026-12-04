import { Database } from "bun:sqlite";
import { dirname, resolve } from "node:path";
import { mkdirSync, lstatSync, existsSync } from "node:fs";
import { VaultError } from "./format";
const applicationId = 1346719820;
export function acquireVaultLease(path: string) {
  const target = resolve(path) + ".lock";
  mkdirSync(dirname(target), { recursive: true, mode: 0o700 });
  if (existsSync(target) && !lstatSync(target).isFile()) throw new VaultError("input");
  const db = new Database(target, { create: true, strict: true });
  try {
    db.exec("PRAGMA busy_timeout=0; PRAGMA trusted_schema=OFF; PRAGMA temp_store=MEMORY");
    const id = db
      .query<{ application_id: number }, []>("PRAGMA application_id")
      .get()?.application_id;
    const tables = db
      .query<{ count: number }, []>(
        "SELECT count(*) AS count FROM sqlite_schema WHERE name NOT LIKE 'sqlite_%'",
      )
      .get()?.count;
    if (id !== applicationId && (id !== 0 || tables !== 0)) throw new VaultError("input");
    if (id === 0) db.exec("PRAGMA application_id=" + applicationId);
    db.exec("PRAGMA locking_mode=EXCLUSIVE; BEGIN EXCLUSIVE");
    let closed = false;
    return {
      path: resolve(path),
      close() {
        if (closed) return;
        closed = true;
        try {
          db.exec("ROLLBACK");
        } finally {
          db.close(true);
        }
      },
    };
  } catch (error) {
    db.close(true);
    throw error;
  }
}
