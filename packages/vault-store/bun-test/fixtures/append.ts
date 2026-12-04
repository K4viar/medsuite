import { openVault } from "../../src/index";
import { passphrase, reducer } from "../helpers";
import { CommandSchema } from "../../src/format";
import { Schema } from "effect";

const path = process.argv[2];
if (!path) throw new Error("Owned fixture path required");
const input = Schema.decodeUnknownSync(CommandSchema)(
  await new Response(Bun.stdin.stream()).json(),
);
const vault = await openVault(path, passphrase);
try {
  console.log(JSON.stringify({ result: vault.append(input, reducer) }));
} catch {
  console.log(JSON.stringify({ refused: true }));
  process.exitCode = 2;
} finally {
  vault.close();
}
