import { expect, test } from "bun:test";
import { randomBytes } from "node:crypto";
import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  readdirSync,
  rmSync,
  statSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { basename, join } from "node:path";
import { createVault, openVault, publishSnapshot, restoreSnapshot } from "../src/index";
import { replicateRepositoryImage } from "../src/backup-repository";
import { command, passphrase, reducer, sentinels } from "./helpers";

function files(directory: string): string[] {
  return readdirSync(directory, { withFileTypes: true }).flatMap((entry) =>
    entry.isDirectory() ? files(join(directory, entry.name)) : [join(directory, entry.name)],
  );
}

test("repository versions restore independently, share unchanged encrypted objects and reject corrupted replica objects", async () => {
  const root = mkdtempSync(join(tmpdir(), "pluma-repository-adversarial-"));
  const staging = join(root, "staging");
  const primary = join(root, "primary");
  const replica = join(root, "replica");
  for (const path of [staging, primary, replica]) mkdirSync(path);
  try {
    const vault = await createVault(join(root, "live.pepvault"), passphrase);
    try {
      const patient = vault.append(command(), reducer);
      const blob = crypto.randomUUID();
      const bytes = randomBytes(4 * 1024 * 1024);
      vault.writeBlob(patient.scopeId, blob, [bytes]);
      const first = await publishSnapshot(vault, staging, primary, { repository: true });
      const before = new Set(files(join(primary, ".pluma-repository-v1")));
      vault.append(
        command({
          scopeId: patient.scopeId,
          streamId: patient.streamId,
          expectedHead: patient.head,
          type: "PatientDemographicsCorrected.v1",
          payload: {
            fullName: "Correction",
            cpf: sentinels[1],
            note: "After first recovery point",
          },
        }),
        reducer,
      );
      const second = await publishSnapshot(vault, staging, primary, { repository: true });
      const after = files(join(primary, ".pluma-repository-v1"));
      expect(first.path).not.toBe(second.path);
      expect(after.some((path) => before.has(path))).toBe(true);
      const oldBytes = [...before].reduce((total, path) => total + statSync(path).size, 0);
      const added = after
        .filter((path) => !before.has(path))
        .reduce((total, path) => total + statSync(path).size, 0);
      console.log("archive repository benchmark (synthetic 4 MiB encrypted attachment):", {
        oldBytes,
        added,
      });
      expect(added).toBeLessThan(oldBytes);
      for (const path of after) {
        expect(readFileSync(path).includes(Buffer.from(sentinels[0]))).toBe(false);
      }
      const remote = join(replica, basename(second.path));
      await replicateRepositoryImage(second.path, remote, second.sha256);
      await replicateRepositoryImage(second.path, remote, second.sha256);
      const oldTarget = join(root, "old.pepvault");
      const newTarget = join(root, "new.pepvault");
      await restoreSnapshot(first.path, passphrase, oldTarget, { sha256: first.sha256 });
      await restoreSnapshot(remote, passphrase, newTarget, { sha256: second.sha256 });
      for (const [path, expected] of [
        [oldTarget, 1],
        [newTarget, 2],
      ] as const) {
        const restored = await openVault(path, passphrase);
        try {
          expect(restored.readStream(patient.streamId)).toHaveLength(expected);
          expect(restored.readBlob(blob)).toEqual(bytes);
        } finally {
          restored.close();
        }
      }
      const object = files(join(replica, ".pluma-repository-v1"))[0]!;
      const original = readFileSync(object);
      const damaged = Buffer.from(original);
      damaged[damaged.length - 1] = damaged[damaged.length - 1]! ^ 1;
      writeFileSync(object, damaged);
      const failed = join(root, "failed.pepvault");
      await expect(
        restoreSnapshot(remote, passphrase, failed, { sha256: second.sha256 }),
      ).rejects.toThrow();
      expect(existsSync(failed)).toBe(false);
      await expect(replicateRepositoryImage(second.path, remote, second.sha256)).rejects.toThrow();
      writeFileSync(object, original);
      rmSync(object);
      await expect(
        restoreSnapshot(remote, passphrase, failed, { sha256: second.sha256 }),
      ).rejects.toThrow();
      expect(existsSync(failed)).toBe(false);
    } finally {
      vault.close();
    }
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
}, 30000);
