import type { Database } from "bun:sqlite";
import { createHash } from "node:crypto";
import { VaultError } from "./format";

type Table = { name: string; columns: string[] };
type Change = {
  id: bigint;
  first_hash: Uint8Array | null;
  last_hash: Uint8Array | null;
  valid: bigint;
};

function identifier(name: string) {
  if (!/^[a-z][a-z0-9_]*$/u.test(name)) throw new VaultError("schema");
  return '"' + name + '"';
}

function tablesOf(db: Database): Table[] {
  return db
    .query<{ name: string }, []>(
      "SELECT name FROM main.sqlite_schema WHERE type='table' AND name NOT IN ('sqlite_sequence','vault_verification') ORDER BY name COLLATE BINARY",
    )
    .all()
    .map(({ name }) => {
      if (name.startsWith("sqlite_")) throw new VaultError("schema");
      const columns = db
        .query<{ name: string }, []>("PRAGMA main.table_info(" + identifier(name) + ")")
        .all()
        .map((c) => c.name);
      if (columns.length === 0 || columns.length > 30) throw new VaultError("schema");
      return { name, columns };
    });
}

function registerHasher(db: Database) {
  db.function(
    "vault_row_digest",
    { safeIntegers: true, varargs: true, deterministic: true },
    (textBits: bigint, ...values: (bigint | number | Uint8Array | null)[]) => {
      const digest = createHash("sha256");
      const header = Buffer.allocUnsafe(9);
      const mask = Number(textBits);
      for (const [index, value] of values.entries()) {
        if (typeof value === "bigint") {
          header[0] = 1;
          header.writeBigInt64BE(value, 1);
        } else if (typeof value === "number") {
          header[0] = 2;
          header.writeDoubleBE(value, 1);
        } else if (value === null) {
          header.fill(0);
        } else {
          header[0] = (mask & (1 << index)) === 0 ? 3 : 4;
          header.writeDoubleBE(value.byteLength, 1);
        }
        digest.update(header);
        if (value instanceof Uint8Array) digest.update(value);
      }
      return digest.digest();
    },
  );
}

function hashExpression(table: Table, alias: string) {
  const fields = ["rowid", ...table.columns].map((column) => alias + "." + identifier(column));
  const text = fields.map((field) => "(typeof(" + field + ")='text')");
  const mask = text.map((check, index) => "(" + check + "<<" + index + ")").join("|");
  const binary = fields.map(
    (field, index) => "iif(" + text[index] + ",cast(" + field + " AS BLOB)," + field + ")",
  );
  return "vault_row_digest(" + mask + "," + binary.join(",") + ")";
}

function installTriggers(db: Database, table: Table) {
  const name = identifier(table.name);
  const record = (row: "OLD" | "NEW") => {
    const hash = hashExpression(table, row);
    const before = row === "OLD" ? hash : "NULL";
    const after = row === "NEW" ? hash : "NULL";
    return `INSERT INTO vault_write_witness(tab,id,first_hash,last_hash,valid)
      VALUES('${table.name}',${row}.rowid,${before},${after},1)
      ON CONFLICT(tab,id) DO UPDATE SET
        valid=valid AND last_hash IS excluded.first_hash, last_hash=excluded.last_hash;`;
  };
  const remove = record("OLD");
  const insert = record("NEW");
  for (const [event, body] of [
    ["insert", insert],
    ["update", remove + insert],
    ["delete", remove],
  ] as const) {
    db.exec(
      `CREATE TEMP TRIGGER witness_${table.name}_${event} AFTER ${event} ON main.${name} BEGIN ${body} END`,
    );
  }
}

function sequenceValid(db: Database) {
  const status = db
    .query<{ valid: number }, []>(
      `SELECT (
    (NOT EXISTS(SELECT 1 FROM main.sqlite_sequence) AND NOT EXISTS(SELECT 1 FROM main.clinical_facts))
    OR ((SELECT count(*) FROM main.sqlite_sequence)=1 AND EXISTS(
      SELECT 1 FROM main.sqlite_sequence WHERE name='clinical_facts'
      AND typeof(seq)='integer' AND seq=(SELECT max(global_seq) FROM main.clinical_facts)
    ))) AS valid`,
    )
    .get();
  return Number(status?.valid) === 1;
}

export class LogicalWitness {
  private constructor(
    private readonly writer: Database,
    private readonly tables: Table[],
    private baseline: string | undefined,
  ) {}

  static digest(db: Database): string {
    const witness = LogicalWitness.start(db);
    if (!witness.baseline) throw new VaultError("integrity");
    return witness.baseline;
  }

  static start(db: Database, expectedDigest?: string) {
    if (expectedDigest !== undefined && !/^[0-9a-f]{64}$/u.test(expectedDigest))
      throw new VaultError("integrity");
    registerHasher(db);
    return db.transaction(() => {
      const tables = tablesOf(db);
      db.exec(
        "CREATE TEMP TABLE vault_write_witness(tab TEXT NOT NULL,id INTEGER NOT NULL,first_hash BLOB,last_hash BLOB,valid INTEGER NOT NULL, PRIMARY KEY(tab,id)) WITHOUT ROWID, STRICT",
      );
      for (const table of tables) installTriggers(db, table);
      const witness = new LogicalWitness(db, tables, expectedDigest);
      if (expectedDigest === undefined) {
        const value = witness.compute(db);
        if (!value) throw new VaultError("integrity");
        witness.baseline = value;
      }
      return witness;
    })();
  }

  finish(snapshot: Database = this.writer): string | null {
    try {
      if (snapshot !== this.writer) registerHasher(snapshot);
      return snapshot.transaction(() => this.compute(snapshot))();
    } catch {
      return null;
    }
  }

  private compute(snapshot: Database) {
    if (!sequenceValid(snapshot)) return null;
    const original = createHash("sha256");
    const current = createHash("sha256");
    const tracked = this.writer
      .query<Change, [string]>(
        "SELECT id,first_hash,last_hash,valid FROM temp.vault_write_witness WHERE tab=? ORDER BY id",
      )
      .safeIntegers(true);
    for (const table of this.tables) {
      const prefix = "T" + table.name + "\0";
      original.update(prefix);
      current.update(prefix);
      const edits = tracked.iterate(table.name);
      try {
        let edit = edits.next().value;
        const rows = snapshot
          .query<{ id: bigint; hash: Uint8Array }, []>(
            "SELECT t.rowid AS id," +
              hashExpression(table, "t") +
              " AS hash FROM main." +
              identifier(table.name) +
              " AS t NOT INDEXED ORDER BY t.rowid",
          )
          .safeIntegers(true);
        const accountDeletion = (change: Change) => {
          if (change.valid !== 1n || change.last_hash !== null) throw new VaultError("integrity");
          if (change.first_hash !== null) original.update("R").update(change.first_hash);
        };
        for (const row of rows.iterate()) {
          while (edit && edit.id < row.id) {
            accountDeletion(edit);
            edit = edits.next().value;
          }
          current.update("R").update(row.hash);
          if (edit?.id === row.id) {
            if (
              edit.valid !== 1n ||
              !edit.last_hash ||
              !Buffer.from(row.hash).equals(edit.last_hash)
            )
              return null;
            if (edit.first_hash) original.update("R").update(edit.first_hash);
            edit = edits.next().value;
          } else {
            original.update("R").update(row.hash);
          }
        }
        while (edit) {
          accountDeletion(edit);
          edit = edits.next().value;
        }
      } finally {
        edits.return?.();
      }
    }
    const previous = original.digest("hex");
    return this.baseline !== undefined && previous !== this.baseline ? null : current.digest("hex");
  }
}
