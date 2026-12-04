import { parseArgs } from "node:util";
import {
  openVault,
  publishSnapshot,
  restoreSnapshot,
  readCheckpoint,
} from "../packages/vault-store/src/index";
import { recoveryInput } from "./vault-input";
async function main() {
  const { values, positionals, tokens } = parseArgs({
    args: process.argv.slice(2),
    options: {
      vault: { type: "string" },
      "local-directory": { type: "string" },
      directory: { type: "string" },
      snapshot: { type: "string" },
      destination: { type: "string" },
      anchor: { type: "string" },
      sha256: { type: "string" },
    },
    allowPositionals: true,
    strict: true,
    tokens: true,
  });
  const seen = new Set<string>();
  for (const token of tokens) {
    if (token.kind === "option") {
      if (seen.has(token.name)) throw new Error("input");
      seen.add(token.name);
    }
  }
  const operation = positionals[0];
  if (
    positionals.length !== 1 ||
    (operation === "create"
      ? !values.vault ||
        !values["local-directory"] ||
        !values.directory ||
        values.snapshot !== undefined ||
        values.destination !== undefined ||
        values.sha256 !== undefined
      : operation === "restore"
        ? !values.snapshot ||
          !values.destination ||
          values.vault !== undefined ||
          values["local-directory"] !== undefined ||
          values.directory !== undefined
        : true)
  )
    throw new Error("input");
  const checkpoint = values.anchor !== undefined ? readCheckpoint(values.anchor) : undefined;
  const passphrase = await recoveryInput();
  if (operation === "restore") {
    const result = await restoreSnapshot(values.snapshot!, passphrase, values.destination!, {
      ...(values.sha256 === undefined ? {} : { sha256: values.sha256 }),
      checkpoint,
    });
    process.stdout.write(JSON.stringify(result) + "\n");
    return;
  }
  const vault = await openVault(values.vault!, passphrase, { readonly: true, checkpoint });
  try {
    const result = await publishSnapshot(vault, values["local-directory"]!, values.directory!);
    process.stdout.write(JSON.stringify(result) + "\n");
  } finally {
    vault.close();
  }
}
void main().catch(() => {
  process.stderr.write("Operação de snapshot recusada.\n");
  process.exitCode = 1;
});
