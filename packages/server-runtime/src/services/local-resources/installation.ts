import { existsSync } from "node:fs";
import { mkdir, readdir, realpath, stat, statfs } from "node:fs/promises";
import { dirname, isAbsolute, join, relative, resolve } from "node:path";
import type { LocalResourceId } from "@medsuite/contracts/ai/local-resources";
import { resourcePackages, type ResourceRelease } from "./catalog";
import { inOrder, installPackage, readReceipt, runProgram, sha256 } from "./artifacts";

export interface ResourceFiles {
  root: string;
  runtime: string;
  model: string;
  python: string;
}

export interface ResourceHost {
  configDirectory: string;
  defaultDirectory: string;
  uv: string;
  project: string;
  ocrSidecar: string;
  nemotronSidecar: string;
  systemTar: string;
}

export function installPaths(
  root: string,
  id: LocalResourceId,
  release: ResourceRelease,
): ResourceFiles {
  const runtime = join(root, resourcePackages[release.runtime].path + (id === "ocr" ? "-ocr" : ""));
  return {
    root,
    runtime,
    model: join(root, resourcePackages[release.model].path),
    python: join(runtime, ".venv", "Scripts", "python.exe"),
  };
}

const isSynced =
  /(?:^|[\\/])(?:OneDrive[^\\/]*|Dropbox|iCloudDrive|Google Drive|My Drive)(?:[\\/]|$)/iu;
const rejectDirectory = () =>
  new Error("Escolha uma pasta local curta, com até 110 caracteres, fora do OneDrive.");

export async function dataDirectory(path: string) {
  if (!isAbsolute(path) || !/^[a-z]:[\\/]/iu.test(path) || path.length > 110 || isSynced.test(path))
    throw rejectDirectory();
  const candidate = resolve(path);
  if (dirname(candidate) === candidate) throw rejectDirectory();
  let ancestor = candidate;
  while (!existsSync(ancestor)) ancestor = dirname(ancestor);
  const resolved = resolve(await realpath(ancestor), relative(ancestor, candidate));
  const synced = [
    process.env.OneDrive,
    process.env.OneDriveCommercial,
    process.env.OneDriveConsumer,
  ];
  if (
    !/^[a-z]:[\\/]/iu.test(resolved) ||
    isSynced.test(resolved) ||
    resolved.length > 110 ||
    synced.some(
      (dir) => dir && (resolved.toLowerCase() + "\\").startsWith(resolve(dir).toLowerCase() + "\\"),
    )
  )
    throw rejectDirectory();
  await mkdir(resolved, { recursive: true });
  return resolved;
}

async function verifyPackage(
  root: string,
  path: string,
  files: (typeof resourcePackages)[keyof typeof resourcePackages]["files"],
  signal: AbortSignal,
) {
  const directory = join(root, path);
  await inOrder(files, async (file) => {
    signal.throwIfAborted();
    if (!file.unpack) {
      if ((await sha256(join(directory, file.name))) !== file.sha256)
        throw new Error("A integridade de " + file.name + " mudou. Reinstale o recurso.");
      return;
    }
    const unpacked = join(directory, file.unpack);
    const receipt = await readReceipt(unpacked, file);
    await inOrder(Object.entries(receipt), async ([entry, hash]) => {
      signal.throwIfAborted();
      if (isAbsolute(entry) || entry.startsWith(".."))
        throw new Error("O inventário do pacote contém um caminho inesperado.");
      if ((await sha256(join(unpacked, entry))) !== hash)
        throw new Error("A integridade do pacote " + file.name + " mudou. Reinstale o recurso.");
    });
  });
}

export async function occupiedBytes(directory: string) {
  let bytes = 0;
  await inOrder(
    await readdir(directory, { recursive: true, withFileTypes: true }),
    async (entry) => {
      if (entry.isFile()) bytes += (await stat(join(entry.parentPath, entry.name))).size;
    },
  );
  return bytes;
}

function packagesFor(id: LocalResourceId, release: ResourceRelease) {
  const runtime = resourcePackages[release.runtime];
  return [
    { ...runtime, path: runtime.path + (id === "ocr" ? "-ocr" : "") },
    resourcePackages[release.model],
  ];
}

export function downloadBytes(id: LocalResourceId, release: ResourceRelease) {
  return packagesFor(id, release).reduce((total, pkg) => {
    return total + pkg.files.reduce((bytes, file) => bytes + file.bytes, 0);
  }, 0);
}

export async function verifyInstallation(
  root: string,
  id: LocalResourceId,
  release: ResourceRelease,
  signal: AbortSignal,
) {
  await inOrder(packagesFor(id, release), (pkg) =>
    verifyPackage(root, pkg.path, pkg.files, signal),
  );
}

export async function stageInstallation(
  host: ResourceHost,
  id: LocalResourceId,
  release: ResourceRelease,
  root: string,
  signal: AbortSignal,
  progress: (phase: "downloading" | "installing", bytes: number, total: number) => void,
) {
  const download = downloadBytes(id, release);
  const disk = await statfs(root);
  if (disk.bavail * disk.bsize < download + release.workingBytes)
    throw new Error("Espaço em disco insuficiente para preparar este recurso.");
  const files = installPaths(root, id, release);
  let offset = 0;
  await inOrder(packagesFor(id, release), async (pkg) => {
    const base = offset;
    await installPackage(host.systemTar, root, pkg, signal, (bytes) =>
      progress("downloading", base + bytes, download),
    );
    offset += pkg.files.reduce((bytes, file) => bytes + file.bytes, 0);
  });
  if (id === "transcription" || id === "ocr") {
    progress("installing", download, download);
    const executable = join(files.runtime, "python", "python.exe");
    const args = [
      host.uv,
      "sync",
      "--locked",
      "--no-dev",
      "--no-config",
      "--no-python-downloads",
      "--python",
      executable,
      "--project",
      host.project,
      "--link-mode",
      "copy",
      "--quiet",
    ];
    if (id === "transcription") args.push("--extra", "speech");
    await runProgram(args, {
      cwd: files.runtime,
      env: {
        PATH: process.env.PATH,
        SYSTEMROOT: process.env.SYSTEMROOT,
        TEMP: process.env.TEMP,
        TMP: process.env.TMP,
        UV_CACHE_DIR: join(root, ".uv-cache"),
        UV_PROJECT_ENVIRONMENT: join(files.runtime, ".venv"),
      },
      signal,
    });
  }
  return files;
}
