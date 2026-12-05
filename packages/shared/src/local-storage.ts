type Join = (...parts: string[]) => string;

export function localDataHome(
  platform: string,
  env: Readonly<Record<string, string | undefined>>,
  home: string,
  join: Join,
): string {
  return platform === "win32"
    ? (env.LOCALAPPDATA ?? join(home, "AppData", "Local"))
    : platform === "darwin"
      ? join(home, "Library", "Application Support")
      : (env.XDG_DATA_HOME ?? join(home, ".local", "share"));
}

export function defaultStoragePath(
  home: string,
  component: string,
  join: Join,
  exists: (path: string) => boolean,
): string {
  const current = join(home, "pluma-health", component);
  const legacy = join(home, "pep-local", component);
  if (exists(current)) return current;
  if (exists(legacy)) return legacy;
  if (component === "clinic.pepvault" && exists(join(home, "pep-local", "vault.meta.json")))
    return legacy;
  return current;
}
