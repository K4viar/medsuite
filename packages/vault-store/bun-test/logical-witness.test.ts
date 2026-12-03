import { expect, test } from "bun:test";
import { Database } from "bun:sqlite";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { LogicalWitness } from "../src/logical-witness";

function withDatabase(run: (writer: Database, other: Database, fresh: () => Database) => void) {
  const directory = mkdtempSync(join(tmpdir(), "vault-witness-"));
  try {
    const path = join(directory, "synthetic.sqlite");
    using writer = new Database(path);
    using other = new Database(path);
    writer.exec("PRAGMA journal_mode=WAL; PRAGMA trusted_schema=OFF; PRAGMA recursive_triggers=ON");
    writer.exec(
      "CREATE TABLE clinical_facts(global_seq INTEGER PRIMARY KEY AUTOINCREMENT,record BLOB) STRICT",
    );
    writer.exec("CREATE TABLE entries(key TEXT UNIQUE, value ANY) STRICT");
    run(writer, other, () => new Database(path, { readonly: true }));
  } finally {
    rmSync(directory, { recursive: true, force: true });
  }
}

test("transactional writes including replacement, row moves and nested rollback match independent full reads", () => {
  withDatabase((db, _, fresh) => {
    db.exec("INSERT INTO entries(rowid,key,value) VALUES (-1,'a',11),(3,'b',72),(4,'c',NULL)");
    const witness = LogicalWitness.start(db);
    const initial = witness.finish();
    expect(initial).toMatch(/^[0-9a-f]{64}$/u);
    db.exec(
      "BEGIN; DELETE FROM entries; INSERT INTO clinical_facts(record) VALUES (x'ab'); ROLLBACK",
    );
    expect(witness.finish()).toBe(initial);
    db.exec(
      "BEGIN; UPDATE entries SET rowid=7 WHERE rowid=-1; SAVEPOINT s; DELETE FROM entries; ROLLBACK TO s; RELEASE s; COMMIT",
    );
    db.exec(
      "DELETE FROM entries WHERE rowid=4; INSERT OR REPLACE INTO entries(rowid,key,value) VALUES (3,'b',9223372036854775807)",
    );
    db.exec("INSERT INTO clinical_facts(record) VALUES(x'cafe')");
    using snapshot = fresh();
    const now = witness.finish(snapshot);
    expect(now).not.toBe(initial);
    expect(now).toMatch(/^[0-9a-f]{64}$/u);
    const reread = LogicalWitness.start(snapshot);
    expect(reread.finish()).toBe(now);
    expect(() => LogicalWitness.start(db, "")).toThrow();
  });
});

test("a sealed baseline detects changes to a tracked row made between two writes and their rollbacks", () => {
  withDatabase((db, other, fresh) => {
    db.exec("INSERT INTO entries VALUES ('a',0)");
    using first = fresh();
    const digest = LogicalWitness.start(first).finish()!;
    const witness = LogicalWitness.start(db, digest);
    db.exec("UPDATE entries SET value=1");
    other.exec("UPDATE entries SET value=2");
    db.exec(
      "SAVEPOINT rollback_change; UPDATE entries SET value=3; ROLLBACK TO rollback_change; RELEASE rollback_change",
    );
    using snapshot = fresh();
    expect(witness.finish(snapshot)).toBeNull();
    db.exec("UPDATE entries SET value=4");
    expect(witness.finish(snapshot)).toBeNull();
  });
});

test("unobserved row identities, SQL types, byte values, and the autoincrement counter are checked on a fresh connection", () => {
  withDatabase((db, other, fresh) => {
    db.exec(
      "INSERT INTO entries(rowid,key,value) VALUES(21,'a',cast(x'ff' AS TEXT)),(22,'b',9223372036854775807)",
    );
    db.exec("INSERT INTO clinical_facts(record) VALUES(x'cafe')");
    using first = fresh();
    const digest = LogicalWitness.start(first).finish()!;
    const witness = LogicalWitness.start(db, digest);
    using snapshot = fresh();
    for (const [change, restore] of [
      ["UPDATE entries SET rowid=23 WHERE key='a'", "UPDATE entries SET rowid=21 WHERE key='a'"],
      [
        "UPDATE entries SET value=x'ff' WHERE key='a'",
        "UPDATE entries SET value=cast(x'ff' AS TEXT) WHERE key='a'",
      ],
      [
        "UPDATE entries SET value=cast(x'fe' AS TEXT) WHERE key='a'",
        "UPDATE entries SET value=cast(x'ff' AS TEXT) WHERE key='a'",
      ],
      [
        "UPDATE entries SET value=9223372036854775806 WHERE key='b'",
        "UPDATE entries SET value=9223372036854775807 WHERE key='b'",
      ],
      [
        "UPDATE sqlite_sequence SET seq=50 WHERE name='clinical_facts'",
        "UPDATE sqlite_sequence SET seq=1 WHERE name='clinical_facts'",
      ],
      [
        "INSERT INTO sqlite_sequence(name,seq) VALUES ('other',1)",
        "DELETE FROM sqlite_sequence WHERE name='other'",
      ],
    ] as const) {
      other.exec(change);
      expect(witness.finish(snapshot)).toBeNull();
      other.exec(restore);
      expect(witness.finish(snapshot)).toBe(digest);
    }
  });
});
