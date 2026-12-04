import { createHash } from "node:crypto";

export class FactMerkleTree {
  private readonly frontier: Array<Buffer | undefined> = [];
  private count = 0;

  get size(): number {
    return this.count;
  }

  frontierHashes(): Array<string | null> {
    return Array.from(this.frontier, (value) => value?.toString("base64url") ?? null);
  }

  static fromFrontier(count: number, hashes: readonly (string | null)[]): FactMerkleTree {
    if (!Number.isSafeInteger(count) || count < 0 || hashes.length > 53)
      throw new Error("Invalid Merkle frontier");
    const tree = new FactMerkleTree();
    let remaining = count;
    for (const hash of hashes) {
      if (!remaining || (hash !== null) !== (remaining % 2 === 1))
        throw new Error("Invalid Merkle frontier");
      const bytes = hash === null ? undefined : Buffer.from(hash, "base64url");
      if (bytes && (bytes.length !== 32 || bytes.toString("base64url") !== hash))
        throw new Error("Invalid Merkle hash");
      tree.frontier.push(bytes);
      remaining = Math.floor(remaining / 2);
    }
    if (remaining) throw new Error("Incomplete Merkle frontier");
    tree.count = count;
    return tree;
  }

  withAppend(hash: Uint8Array): FactMerkleTree {
    const next = new FactMerkleTree();
    next.frontier.push(...this.frontier);
    next.count = this.count;
    next.append(hash);
    return next;
  }

  append(hash: Uint8Array): void {
    if (this.count >= Number.MAX_SAFE_INTEGER) throw new Error("Merkle tree capacity exceeded");
    let node: Buffer = createHash("sha256")
      .update(Buffer.from([0]))
      .update(hash)
      .digest();
    let previous = this.count++;
    let level = 0;
    while (previous % 2 === 1) {
      node = branch(this.frontier[level]!, node);
      this.frontier[level] = undefined;
      previous = Math.floor(previous / 2);
      level++;
    }
    this.frontier[level] = node;
  }

  root(): string {
    let root: Buffer | undefined;
    for (const node of this.frontier) {
      if (node) root = root ? branch(node, root) : node;
    }
    return (root ?? createHash("sha256").digest()).toString("base64url");
  }
}

function branch(left: Uint8Array, right: Uint8Array): Buffer {
  return createHash("sha256")
    .update(Buffer.from([1]))
    .update(left)
    .update(right)
    .digest();
}
