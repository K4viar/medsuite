import { createHash } from "node:crypto";
import { copyFileSync, existsSync, mkdirSync, readFileSync } from "node:fs";
import { join } from "node:path";

const uvRelease =
  "https://github.com/astral-sh/uv/releases/download/0.13.10/uv-x86_64-pc-windows-msvc.zip";
const archiveHash = "297b3881fe1adfb922becc2c1613202abb41dc83ea5ff43d472aa087ca1f8683";
const executableHash = "9f9f3631112f847c81b2063637ce01f4dd8d65e8ac2a8f4bb1c121f7effa5c76";

function hash(file: string) {
  return createHash("sha256").update(readFileSync(file)).digest("hex");
}

export async function exportPortableResources(root: string, output: string) {
  const source = join(root, "apps", "local-ai");
  const localAi = join(output, "local-ai");
  const project = join(localAi, "portable");
  mkdirSync(project, { recursive: true });
  copyFileSync(join(source, "ocr_sidecar.py"), join(localAi, "ocr_sidecar.py"));
  for (const filename of ["pyproject.toml", "uv.lock", "speech-test.pcm", "ocr-test.png"])
    copyFileSync(join(source, "portable", filename), join(project, filename));
  const uv = join(output, "uv.exe");
  if (existsSync(uv) && hash(uv) === executableHash) return;
  const cache = join(root, "output", "build-tools", "uv");
  mkdirSync(cache, { recursive: true });
  const archive = join(cache, "uv.zip");
  if (!existsSync(archive) || hash(archive) !== archiveHash) {
    const response = await fetch(uvRelease, { signal: AbortSignal.timeout(90_000) });
    if (!response.ok) throw new Error("Não foi possível baixar o uv do pacote desktop.");
    await Bun.write(archive, response);
  }
  if (hash(archive) !== archiveHash) throw new Error("Arquivo uv com SHA-256 inesperado.");
  const tar = process.platform === "win32" ? "tar.exe" : "tar";
  const child = Bun.spawn([tar, "-xf", archive, "-C", cache, "uv.exe"], {
    stdout: "inherit",
    stderr: "inherit",
  });
  if ((await child.exited) !== 0) throw new Error("Falha ao extrair o uv do pacote desktop.");
  const extracted = join(cache, "uv.exe");
  if (hash(extracted) !== executableHash) throw new Error("Executável uv com SHA-256 inesperado.");
  copyFileSync(extracted, uv);
}
