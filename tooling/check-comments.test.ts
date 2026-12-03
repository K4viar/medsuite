import { expect, test } from "bun:test";

const {
  analyzeSuppressionComments,
}: {
  analyzeSuppressionComments: (file: string, source: string) => string[];
} = await import(import.meta.resolve("./check-comments.mjs"));

test("allows explanatory comments and justified lint or ts-expect-error suppressions", () => {
  const source = [
    "// Regular technical explanation.",
    "// eslint-disable-next-line no-await-in-loop -- Ordered chunks must be processed sequentially.",
    "/* eslint-disable jsx-a11y/prefer-tag-over-role -- Inline SVG QR geometry. */",
    "/* eslint-enable jsx-a11y/prefer-tag-over-role */",
    "// @ts-expect-error -- Intentional malformed input test.",
    "export const ok = true;",
  ].join("\n");
  expect(analyzeSuppressionComments("apps/web/src/example.ts", source)).toEqual([]);
});

test("rejects @ts-ignore, @ts-nocheck, and unreasoned suppressions", () => {
  expect(
    analyzeSuppressionComments("apps/web/src/example.ts", "// @ts-ignore\nexport const a = 1;"),
  ).toEqual([expect.stringContaining("instead of @ts-ignore")]);

  expect(
    analyzeSuppressionComments("apps/web/src/example.ts", "// @ts-nocheck\nexport const a = 1;"),
  ).toEqual([expect.stringContaining("@ts-nocheck is forbidden")]);

  expect(
    analyzeSuppressionComments(
      "apps/web/src/example.ts",
      "// @ts-expect-error\nexport const a = 1;",
    ),
  ).toEqual([expect.stringContaining("Add a reason to @ts-expect-error")]);

  expect(
    analyzeSuppressionComments(
      "apps/web/src/example.ts",
      "// eslint-disable-next-line no-await-in-loop\nexport const a = 1;",
    ),
  ).toEqual([expect.stringContaining('Require a "-- <reason>" justification')]);

  expect(
    analyzeSuppressionComments(
      "apps/web/src/example.ts",
      "// oxlint-disable-next-line no-explicit-any -- \nexport const a = 1;",
    ),
  ).toEqual([expect.stringContaining('Require a "-- <reason>" justification')]);
});
