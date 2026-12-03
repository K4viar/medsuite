import { Database } from "bun:sqlite";
import { createHash } from "node:crypto";
import { resolve, join } from "node:path";
import { pathToFileURL } from "node:url";
import { writeFileSync } from "node:fs";
import assert from "node:assert/strict";

const [repo, out] = process.argv.slice(2);
if (!repo || !out) throw Error("Pass the checkout and an existing evidence directory.");
const source = (name: string) =>
  import(pathToFileURL(resolve(repo, "packages/vault-store/src", name)).href);
const { migrate, configure, verifySchema } = await source("schema.ts");
const { FactMerkleTree } = await source("merkle.ts");
const { StreamHistory } = await source("stream-history.ts");
using db = new Database(":memory:", { strict: true });
configure(db, false);
migrate(db);
const schemaHash = verifySchema(db);
const pragma = (name: string, key: string) =>
  db.query("SELECT * FROM pragma_" + name + "(?)").all(key);
const schema = db
  .query(
    "SELECT type,name,tbl_name,sql FROM sqlite_schema WHERE name NOT LIKE 'sqlite_%' ORDER BY type,name",
  )
  .all();
const tables = schema
  .filter((o) => o.type === "table")
  .map(({ name, sql }) => ({
    name,
    sql,
    columns: pragma("table_xinfo", name),
    references: pragma("foreign_key_list", name),
    indexes: pragma("index_list", name).map(
      ({ seq, name: indexName, unique, origin, partial }) => ({
        seq,
        name: indexName,
        unique,
        origin,
        partial,
        columns: pragma("index_info", indexName),
      }),
    ),
  }));
const fk = db.query("PRAGMA foreign_keys").get();
assert.equal(fk.foreign_keys, 1);
writeFileSync(
  join(out, "storage-schema.json"),
  JSON.stringify(
    {
      schemaHash,
      foreignKeys: fk.foreign_keys,
      tables,
      triggers: schema.filter((o) => o.type === "trigger"),
    },
    null,
    2,
  ),
);

const h = (...parts: Uint8Array[]) => {
  const d = createHash("sha256");
  for (const p of parts) d.update(p);
  return d.digest();
};
function root(leaves: Buffer[]): Buffer {
  if (leaves.length === 0) return h();
  if (leaves.length === 1) return h(Buffer.from([0]), leaves[0]);
  const left = 2 ** Math.floor(Math.log2(leaves.length - 1));
  return h(Buffer.from([1]), root(leaves.slice(0, left)), root(leaves.slice(left)));
}
const merkle = new FactMerkleTree();
const leaves = [];
for (let n = 0; n <= 256; n++) {
  const before = merkle.root();
  const expected = root(leaves).toString("base64url");
  assert.equal(before, expected);
  const frontier = merkle.frontierHashes();
  assert.equal(FactMerkleTree.fromFrontier(n, frontier).root(), expected);
  assert.equal(frontier.filter((x) => x !== null).length, n.toString(2).split("1").length - 1);
  const leaf = h(Buffer.from(String(n)));
  const copy = merkle.withAppend(leaf);
  assert.equal(merkle.root(), before);
  merkle.append(leaf);
  assert.equal(copy.root(), merkle.root());
  leaves.push(leaf);
}

type Node = { parents: number[]; rank: number };
const visited = Array<number>(7).fill(0);
function ancestry(graph: Node[], tip: number, selected: boolean): Set<number> {
  const found = new Set<number>();
  function visit(n: number) {
    if (found.has(n)) return;
    found.add(n);
    const parents = graph[n].parents;
    for (const p of selected ? parents.slice(0, 1) : parents) visit(p);
  }
  visit(tip);
  return found;
}
const name = (n: number) => "h" + n;
function check(graph: Node[]) {
  const history = new StreamHistory();
  const prevs = new Set(graph.flatMap((n) => n.parents));
  const tips = graph.map((_, i) => i).filter((i) => !prevs.has(i));
  const shared = [...ancestry(graph, tips[0], true)].filter((n) =>
    tips.every((t) => ancestry(graph, t, true).has(n)),
  );
  const head = shared.toSorted((a, b) => graph[b].rank - graph[a].rank)[0];
  graph.forEach(({ parents, rank }, i) =>
    history.add({
      contentHash: name(i),
      header: {
        streamId: "s",
        scopeId: "p",
        deviceId: "device-" + i,
        streamSeq: rank,
        previousStreamHash: parents.length ? name(parents[0]) : null,
        ...(parents.length === 2 && { mergeParents: [name(parents[1])] }),
      },
    }),
  );
  assert.equal(history.head.contentHash, name(head));
  const conflict = history.conflict();
  assert.equal(conflict !== null, tips.length > 1);
  if (conflict) {
    assert.equal(conflict.commonAncestor.contentHash, name(head));
    assert.deepEqual(
      conflict.alternatives.map((f) => f.contentHash),
      tips.map(name).toSorted(),
    );
  }
  visited[graph.length]++;
  if (graph.length === 6) return;
  for (let i = 0; i < graph.length; i++) {
    check([...graph, { parents: [i], rank: graph[i].rank + 1 }]);
    for (let j = 0; j < graph.length; j++) {
      if (ancestry(graph, i, false).has(j) || ancestry(graph, j, false).has(i)) continue;
      check([...graph, { parents: [i, j], rank: 1 + Math.max(graph[i].rank, graph[j].rank) }]);
    }
  }
}
check([{ parents: [], rank: 1 }]);
console.log(
  JSON.stringify(
    {
      schemaHash,
      tables: tables.length,
      triggers: schema.filter((o) => o.type === "trigger").length,
      merklePrefixSizes: 257,
      graphCountsBySize: visited.slice(1),
      graphs: visited.reduce((a, b) => a + b, 0),
    },
    null,
    2,
  ),
);
