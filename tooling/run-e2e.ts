import { spawn } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
const directory = mkdtempSync(join(tmpdir(), "pep-native-e2e-"));
const api = Bun.serve({ hostname: "127.0.0.1", port: 0, fetch: () => new Response("reserved") });
const web = Bun.serve({ hostname: "127.0.0.1", port: 0, fetch: () => new Response("reserved") });
const apiPort = api.port,
  webPort = web.port;
await api.stop(true);
await web.stop(true);
if (!apiPort || !webPort) throw new Error("Unable to reserve test ports");
const ocrDirectory = join(directory, "local-ai");
const installer = Bun.spawnSync(
  ["uv", "run", "--no-project", "--python", "3.13.16", "apps/local-ai/install.py", "--ocr-only"],
  {
    env: { ...process.env, PEP_LOCAL_LOCAL_AI_DIR: ocrDirectory },
    stdout: "inherit",
    stderr: "inherit",
  },
);
if (installer.exitCode !== 0) {
  rmSync(directory, { recursive: true, force: true });
  throw new Error("Unable to install the pinned OCR engine for browser tests");
}
const child = spawn(
  process.execPath,
  [fileURLToPath(import.meta.resolve("@playwright/test/cli")), "test", ...process.argv.slice(2)],
  {
    stdio: "inherit",
    windowsHide: true,
    env: {
      ...process.env,
      PEP_LOCAL_E2E_ROOT: directory,
      PEP_LOCAL_LOCAL_AI_DIR: ocrDirectory,
      PEP_LOCAL_TEST_VAULT_PATH: join(directory, "clinic.pepvault"),
      PEP_LOCAL_TEST_API_PORT: String(apiPort),
      PEP_LOCAL_TEST_WEB_PORT: String(webPort),
      PEP_LOCAL_TEST_API_URL: "http://127.0.0.1:" + apiPort,
    },
  },
);
const stop = () => {
  child.kill("SIGTERM");
};
process.once("SIGINT", stop);
process.once("SIGTERM", stop);
try {
  process.exitCode = await new Promise<number>((resolve, reject) => {
    child.once("error", reject);
    child.once("exit", (code) => resolve(code ?? 1));
  });
} finally {
  process.removeListener("SIGINT", stop);
  process.removeListener("SIGTERM", stop);
  rmSync(directory, { recursive: true, force: true });
}
