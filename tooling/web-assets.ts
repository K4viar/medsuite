import { readFileSync, readdirSync } from "node:fs";
import { createRequire } from "node:module";
import { dirname, join, relative } from "node:path";
import { fileURLToPath } from "node:url";

const leanRoot = fileURLToPath(new URL("../packages/medcalc-core/lean-engine/", import.meta.url));
const requireWeb = createRequire(new URL("../apps/web/package.json", import.meta.url));
const pdfRoot = dirname(requireWeb.resolve("pdfjs-dist/package.json"));

export function listWebAssets() {
  const leanAssets = readdirSync(leanRoot, { recursive: true, withFileTypes: true })
    .filter((entry) => entry.isFile())
    .map(({ name, parentPath }) => {
      const path = join(parentPath, name);
      return {
        name: join("lean-engine", relative(leanRoot, path)),
        path,
        read: () => readFileSync(path),
      };
    });
  const operatorDocs = ["docs/access-local.md", "docs/security-compliance.md"].map((name) => {
    const path = fileURLToPath(new URL("../" + name, import.meta.url));
    return { name, path, read: () => readFileSync(path) };
  });
  const pdfAssets = ["cmaps", "standard_fonts"].flatMap((folder) =>
    readdirSync(join(pdfRoot, folder), { withFileTypes: true })
      .filter((entry) => entry.isFile())
      .map(({ name }) => {
        const path = join(pdfRoot, folder, name);
        return { name: join("pdfjs", folder, name), path, read: () => readFileSync(path) };
      }),
  );
  const workerPath = join(pdfRoot, "build", "pdf.worker.min.mjs");
  pdfAssets.push({
    name: "pdfjs/pdf.worker.min.mjs",
    path: workerPath,
    read: () => readFileSync(workerPath),
  });
  return [...leanAssets, ...operatorDocs, ...pdfAssets];
}
