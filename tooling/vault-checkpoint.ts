import { parseArgs } from "node:util";
import { openVault, publishCheckpoint, readCheckpoint } from "../packages/vault-store/src/index";
import { recoveryInput } from "./vault-input";

async function main() {
  const { values, positionals, tokens } = parseArgs({
    args: process.argv.slice(2),
    options: {
      vault: { type: "string" },
      directory: { type: "string" },
      anchor: { type: "string" },
    },
    allowPositionals: true,
    strict: true,
    tokens: true,
  });
  const seen = new Set<string>();
  for (const token of tokens)
    if (token.kind === "option") {
      if (seen.has(token.name)) throw new Error("input");
      seen.add(token.name);
    }
  const operation = positionals[0];
  if (
    positionals.length !== 1 ||
    !values.vault ||
    (operation === "publish"
      ? !values.directory || values.anchor !== undefined
      : operation === "verify"
        ? !values.anchor || values.directory !== undefined
        : true)
  )
    throw new Error("input");
  const checkpoint = operation === "verify" ? readCheckpoint(values.anchor!) : undefined;
  const passphrase = await recoveryInput();
  const vault = await openVault(values.vault, passphrase, { readonly: true, checkpoint });
  try {
    const result =
      operation === "publish"
        ? publishCheckpoint(vault, values.directory!)
        : { ok: true, ...vault.verifyCheckpoint(checkpoint) };
    process.stdout.write(JSON.stringify(result) + "\n");
  } finally {
    vault.close();
  }
}
void main().catch(() => {
  process.stderr.write("Operação de checkpoint recusada.\n");
  process.exitCode = 1;
});
