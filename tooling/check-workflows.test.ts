import { describe, expect, test } from "bun:test";
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";

const workflowsDir = join(import.meta.dir, "..", ".github", "workflows");
const workflowFiles = readdirSync(workflowsDir)
  .filter((name) => name.endsWith(".yml") || name.endsWith(".yaml"))
  .toSorted();

const shaPinnedUses = /^[\w.-]+\/[\w./-]+@[0-9a-f]{40}$/u;

describe("GitHub Actions workflow hardening", () => {
  test("discovers repository workflows", () => {
    expect(workflowFiles.length).toBeGreaterThan(0);
  });

  for (const file of workflowFiles) {
    const content = readFileSync(join(workflowsDir, file), "utf8");

    test(`${file} keeps read-only permissions and avoids pull_request_target`, () => {
      expect(content).not.toContain("pull_request_target");
      expect(content).toMatch(/^permissions:\r?\n {2}contents: read\r?$/mu);
      expect(content).not.toMatch(/\bwrite-all\b/u);
      expect(content).not.toMatch(/^\s+[\w-]+:\s*write\b/mu);
    });

    test(`${file} pins every external action to a 40-char commit SHA`, () => {
      const lines = content.split(/\r?\n/u);
      for (const line of lines) {
        const trimmed = line.trimStart();
        const match = /^(?:-\s+)?uses:\s*([^\s#]+)/u.exec(trimmed);
        if (!match?.[1]) continue;
        const target = match[1].replace(/^['"]|['"]$/gu, "");
        if (target.startsWith("./") || target.startsWith("docker://")) continue;
        expect(target).toMatch(shaPinnedUses);
      }
    });

    test(`${file} disables credential persistence on actions/checkout`, () => {
      const lines = content.split(/\r?\n/u);
      for (let index = 0; index < lines.length; index += 1) {
        if (!/^\s*-\s*uses:\s*actions\/checkout@/u.test(lines[index] ?? "")) continue;
        const block: string[] = [];
        for (let cursor = index + 1; cursor < lines.length; cursor += 1) {
          const next = lines[cursor] ?? "";
          if (/^\s*-\s/u.test(next) || /^\S/u.test(next)) break;
          block.push(next);
        }
        expect(block.join("\n")).toContain("persist-credentials: false");
      }
    });

    test(`${file} verifies SHA-256 digests when downloading elan`, () => {
      if (!content.includes("leanprover/elan/releases/download/")) return;
      expect(content).toMatch(/sha256sum|shasum -a 256|Get-FileHash -Algorithm SHA256/u);
    });
  }
});
