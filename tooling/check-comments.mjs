import { readFileSync } from "node:fs";
import { parseSync } from "oxc-parser";

function stripCommentDelimiters(comment) {
  if (comment.startsWith("//")) return comment.slice(2).trim();
  if (comment.startsWith("/*") && comment.endsWith("*/")) return comment.slice(2, -2).trim();
  return comment.trim();
}

function hasReason(text) {
  return text.replace(/\s+/gu, "").length >= 4;
}

export function analyzeSuppressionComments(file, source) {
  if (file.startsWith("packages/medcalc-core/lean-engine/")) return [];
  if (!/\.(?:[cm]?[jt]s|[jt]sx)$/u.test(file)) return [];
  const { comments, errors } = parseSync(file, source);
  if (errors.length) return [`${file}: Cannot parse comments: ${errors[0].message}`];

  const findings = [];
  for (const { start, end } of comments) {
    const body = stripCommentDelimiters(source.slice(start, end));
    const line = source.slice(0, start).split("\n").length;

    if (/^@ts-ignore\b/u.test(body)) {
      findings.push(
        `${file}:${line}: suppression: Use @ts-expect-error -- <reason> instead of @ts-ignore.`,
      );
      continue;
    }
    if (/^@ts-nocheck\b/u.test(body)) {
      findings.push(`${file}:${line}: suppression: @ts-nocheck is forbidden.`);
      continue;
    }
    const tsExpect = /^@ts-expect-error\b(.*)$/su.exec(body);
    if (tsExpect) {
      const reason = tsExpect[1].replace(/^\s*(?:--|:)\s*/u, "").trim();
      if (!hasReason(reason)) {
        findings.push(
          `${file}:${line}: suppression: Add a reason to @ts-expect-error (e.g. @ts-expect-error -- <reason>).`,
        );
      }
      continue;
    }
    const lintDisable = /^(?:eslint|oxlint)-disable(?:-next-line|-line)?\b(.*)$/su.exec(body);
    if (lintDisable) {
      const rest = lintDisable[1];
      const separator = rest.indexOf("--");
      const reason = separator >= 0 ? rest.slice(separator + 2).trim() : "";
      if (!hasReason(reason)) {
        findings.push(
          `${file}:${line}: suppression: Require a "-- <reason>" justification on lint disable directives.`,
        );
      }
    }
  }
  return findings;
}

if (import.meta.main) {
  const git = Bun.spawnSync(
    ["git", "ls-files", "--cached", "--others", "--exclude-standard", "-z"],
    { stderr: "inherit" },
  );
  if (git.exitCode !== 0) process.exit(git.exitCode ?? 1);

  const files = new Set(git.stdout.toString().split("\0"));
  const findings = [];
  for (const file of files) {
    if (!file || !/\.(?:[cm]?[jt]s|[jt]sx)$/u.test(file)) continue;
    try {
      findings.push(...analyzeSuppressionComments(file, readFileSync(file, "utf8")));
    } catch (error) {
      if (error.code !== "ENOENT")
        findings.push(`${file}: Cannot check comments: ${error.message}`);
    }
  }
  if (findings.length > 0) {
    console.error(findings.join("\n"));
    process.exitCode = 1;
  }
}
