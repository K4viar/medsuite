import { existsSync, lstatSync, readdirSync, realpathSync, rmSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";
import { isAbsolute, join, relative, resolve } from "node:path";

interface StorageLayout {
  appData: string;
  dataHome: string;
  platform: NodeJS.Platform;
}

function storageProfiles(layout: StorageLayout): string[] {
  return [
    join(layout.appData, "Pluma Health"),
    ...(layout.platform === "win32"
      ? [join(layout.appData, "MedSuite")]
      : [join(layout.appData, "@medsuite", "desktop")]),
  ];
}

function hasState(path: string): boolean {
  return ["clinic.pepvault", "vault.meta.json", "desktop-config.json", "local-resources.json"].some(
    (name) => existsSync(join(path, name)),
  );
}

export function selectProfile(layout: StorageLayout): string {
  const [current, ...legacy] = storageProfiles(layout);
  if (hasState(current!)) return current!;
  return (
    legacy.find(hasState) ??
    (existsSync(current!) ? current! : (legacy.find(existsSync) ?? current!))
  );
}

export function cleanupTargets(layout: StorageLayout, scope: "ai" | "all"): string[] {
  const profiles = storageProfiles(layout);
  const dataRoots = ["pluma-health", "pep-local"].map((name) => join(layout.dataHome, name));
  const managed = [
    ...profiles.map((profile) => join(profile, "resources")),
    ...(layout.platform === "win32"
      ? ["Pluma Health", "MedSuite"].map((name) => join(layout.dataHome, name, "data"))
      : []),
  ];
  if (scope === "ai")
    return [
      ...managed.flatMap((root) =>
        ["models", "runtimes", ".uv-cache"].map((name) => join(root, name)),
      ),
      ...dataRoots.flatMap((root) => ["local-ai", "nemotron"].map((name) => join(root, name))),
    ];
  return [
    ...profiles,
    ...dataRoots,
    ...(layout.platform === "win32"
      ? managed.filter((root) => !profiles.some((profile) => root === join(profile, "resources")))
      : []),
  ];
}

// Never follow a redirected root or a symbolic-link/junction ancestor. Node's rm
// removes nested symbolic links themselves rather than their targets.
function verifiedTarget(path: string, bases: readonly string[]): string | undefined {
  const target = resolve(path);
  const base = bases
    .map((item) => resolve(item))
    .find((item) => {
      const suffix = relative(item, target);
      return suffix !== "" && !isAbsolute(suffix) && !suffix.startsWith("..");
    });
  if (!base) throw new Error("Diretório fora das pastas autorizadas: " + target);
  if (!existsSync(base)) return undefined;
  const canonicalBase = realpathSync(base);
  let cursor = base;
  for (const part of relative(base, target).split(/[\\/]/u)) {
    cursor = join(cursor, part);
    try {
      const entry = lstatSync(cursor);
      if (entry.isSymbolicLink() || !entry.isDirectory())
        throw new Error("Pasta redirecionada ou inválida: " + cursor);
      if (realpathSync(cursor) !== join(canonicalBase, relative(base, cursor)))
        throw new Error("Pasta redirecionada: " + cursor);
    } catch (error) {
      if (error instanceof Error && "code" in error && error.code === "ENOENT") return undefined;
      throw error;
    }
  }
  return target;
}

function verifyInactiveVaults(path: string, scope: "ai" | "all"): void {
  for (const entry of readdirSync(path, { withFileTypes: true })) {
    const child = join(path, entry.name);
    if (entry.isSymbolicLink()) continue;
    if (entry.isDirectory()) {
      verifyInactiveVaults(child, scope);
      continue;
    }
    if (scope === "ai" && /(?:\.pepvault(?:$|[.-])|^vault\.meta\.json$)/iu.test(entry.name))
      throw new Error(
        "A pasta de IA contém dados clínicos; nenhum arquivo será removido: " + child,
      );
    if (scope === "all" && entry.name.endsWith(".pepvault.lock")) {
      const db = new DatabaseSync(child, { open: true, timeout: 0 });
      try {
        db.exec("PRAGMA busy_timeout=0; BEGIN EXCLUSIVE; ROLLBACK");
      } finally {
        db.close();
      }
    }
  }
}

export function cleanLocalData(layout: StorageLayout, scope: "ai" | "all") {
  const removed: string[] = [];
  const failed: string[] = [];
  const targets: string[] = [];
  for (const path of new Set(cleanupTargets(layout, scope))) {
    try {
      const target = verifiedTarget(path, [layout.appData, layout.dataHome]);
      if (!target) continue;
      verifyInactiveVaults(target, scope);
      targets.push(target);
    } catch (error) {
      failed.push(path + ": " + (error instanceof Error ? error.message : String(error)));
    }
  }
  // Fail closed before deleting anything if a target is redirected, busy or
  // unexpectedly contains clinical data in AI-only mode.
  if (failed.length) return { removed, failed };
  for (const target of targets) {
    try {
      rmSync(target, { recursive: true, force: true, maxRetries: 3, retryDelay: 200 });
      removed.push(target);
    } catch (error) {
      failed.push(target + ": " + (error instanceof Error ? error.message : String(error)));
    }
  }
  return { removed, failed };
}
