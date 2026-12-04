import { mkdirSync, rmSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";

const desktopRoot = resolve(import.meta.dir, "..");
const outdir = join(desktopRoot, "dist");

rmSync(outdir, { recursive: true, force: true });
mkdirSync(outdir, { recursive: true });

const results = await Promise.all(
  ["src/main.ts", "src/preload.ts"].map(async (entrypoint) => ({
    entrypoint,
    result: await Bun.build({
      entrypoints: [join(desktopRoot, entrypoint)],
      outdir,
      target: "node",
      format: "cjs",
      external: ["electron"],
      sourcemap: "none",
    }),
  })),
);

for (const { entrypoint, result } of results) {
  if (!result.success) {
    for (const log of result.logs) {
      console.error(log.message);
    }
    throw new Error(`Falha ao compilar ${entrypoint}`);
  }
}

writeFileSync(join(outdir, "package.json"), `${JSON.stringify({ type: "commonjs" }, null, 2)}\n`);
