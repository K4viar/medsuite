import { mergeAttributes } from "@tiptap/react";
import { execFileSync } from "node:child_process";
import { createRequire } from "node:module";
import { execPath } from "node:process";
import { pathToFileURL } from "node:url";
import { describe, expect, it } from "bun:test";

describe("patched Tiptap dependency boundaries", () => {
  it("does not turn a JSON prototype key into inherited DOM attributes", () => {
    const hostile = JSON.parse('{"__proto__":{"data-security-canary":"inherited"}}');
    const attributes = mergeAttributes({ class: "clinical-content", title: "legitimate" }, hostile);
    expect(Object.getPrototypeOf(attributes)).toBe(Object.prototype);
    expect(attributes["data-security-canary"]).toBeUndefined();
    expect(attributes.class).toBe("clinical-content");
    expect(attributes.title).toBe("legitimate");
    expect(Object.prototype).not.toHaveProperty("data-security-canary");
  });

  it("completes full hostile Markdown tokens within an isolated CPU budget", () => {
    const require = createRequire(import.meta.url);
    const core = createRequire(require.resolve("@tiptap/react")).resolve("@tiptap/core");
    // GHSA-j95f-988m-3j2f affects both complete public tokenizer entry points.
    const script = String.raw`
      import assert from 'node:assert/strict';
      import { createAtomBlockMarkdownSpec, createInlineMarkdownSpec } from ${JSON.stringify(pathToFileURL(core).href)};
      const block = createAtomBlockMarkdownSpec({ nodeName: 'probe' }).markdownTokenizer;
      const inline = createInlineMarkdownSpec({ nodeName: 'probe', selfClosing: true }).markdownTokenizer;
      assert.ok(block.tokenize(':::probe {title="control"} :::\n', [], {}));
      assert.ok(inline.tokenize('[probe title="control"]', [], {}));
      block.tokenize(':::probe {' + '__QUOTED_0'.repeat(2048) + '__QUOTED_0__} :::\n', [], {});
      inline.tokenize('[probe ' + '0'.repeat(98304) + ']', [], {});
      process.stdout.write('tokenizers-completed');
    `;
    const output = execFileSync(execPath, ["--input-type=module", "-e", script], {
      encoding: "utf8",
      timeout: 3000,
      maxBuffer: 4096,
    });
    expect(output).toBe("tokenizers-completed");
  });
});
